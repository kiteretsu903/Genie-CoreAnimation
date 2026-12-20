import AppKit
import CGSPrivate

/// The existing passage sampled into CA mesh keyframes. Source/window coordinates
/// stay Cocoa-global at the API boundary; the passage itself uses top-left pixels.
struct GenieLayerTrajectory {
    let source: CGRect
    let viewport: CGRect
    let target: CGRect
    let direction: GenieDirection
    let corrected: CGRect?
    let pixel: CGFloat
    let easing: EasingType
    var timing: GenieTimingProfile = .standard
    private static let axialSamples = 80
    var columns: Int { vertical ? 2 : Self.axialSamples }
    var rows: Int { vertical ? Self.axialSamples : 2 }
    private var vertical: Bool { direction == .bottom || direction == .top || direction == .auto }
    func local(_ point: CGPoint) -> CGPoint {
        CGPoint(x:(point.x-viewport.minX)/viewport.width,y:(point.y+viewport.maxY)/viewport.height)
    }
    var from: [CGPoint] {
        (0..<columns*rows).map { i in
            local(CGPoint(x:source.minX+CGFloat(i%columns)/CGFloat(columns-1)*source.width,
                          y:-source.maxY+CGFloat(i/columns)/CGFloat(rows-1)*source.height))
        }
    }
    func points(at progress: Double) -> [CGPoint] {
        let progress = timing.value(progress)
        let retreat = CGFloat(easing.function(progress))
        var frame=source
        if let corrected {
            frame.origin.x += (corrected.minX-source.minX)*retreat
            frame.origin.y += (corrected.minY-source.minY)*retreat
        }
        let passage=GeniePassage(frame:CGRect(x:frame.minX,y:-frame.maxY,width:frame.width,height:frame.height),
            entry:CGRect(x:target.minX,y:-target.maxY,width:target.width,height:target.height),
            direction:direction,time:CGFloat(progress),pixel:pixel)
        return (0..<columns*rows).map { i in
            let x=CGFloat(i%columns)/CGFloat(columns-1),y=CGFloat(i/columns)/CGFloat(rows-1)
            return local(passage.hasVisibleArea ? passage.point(x:x,y:y) : passage.terminalPoint(x:x,y:y))
        }
    }
    /// Maps the live backdrop's outline through exactly the same prepared mesh.
    /// Native behind-window blur cannot itself be rasterized/mesh transformed.
    func materialOutline(mesh:[CGPoint],inset:CGFloat,radius:CGFloat) -> CGPath {
        func map(_ p:CGPoint)->CGPoint {
            let x=min(1,max(0,p.x/source.width))*CGFloat(columns-1)
            let y=min(1,max(0,p.y/source.height))*CGFloat(rows-1)
            let col=min(columns-2,Int(x)),row=min(rows-2,Int(y))
            let tx=x-CGFloat(col),ty=y-CGFloat(row)
            let a=mesh[row*columns+col],b=mesh[row*columns+col+1]
            let c=mesh[(row+1)*columns+col],d=mesh[(row+1)*columns+col+1]
            let px=(a.x+(b.x-a.x)*tx)*(1-ty)+(c.x+(d.x-c.x)*tx)*ty
            let py=(a.y+(b.y-a.y)*tx)*(1-ty)+(c.y+(d.y-c.y)*tx)*ty
            return CGPoint(x:px*viewport.width,y:py*viewport.height)
        }
        let rect=CGRect(origin:.zero,size:source.size).insetBy(dx:inset,dy:inset)
        let outline=CGPath(roundedRect:rect,cornerWidth:radius,cornerHeight:radius,transform:nil)
        let path=CGMutablePath();var last=CGPoint.zero;var first=CGPoint.zero
        outline.applyWithBlock { element in
            let e=element.pointee
            switch e.type {
            case .moveToPoint:last=e.points[0];first=last;path.move(to:map(last))
            case .addLineToPoint, .closeSubpath:
                // A rounded rect can start midway along the right edge. Its
                // closing span must bend through the mesh like any other line.
                let end = e.type == .closeSubpath ? first : e.points[0]
                for i in 1...24 {let t=CGFloat(i)/24;path.addLine(to:map(CGPoint(x:last.x+(end.x-last.x)*t,y:last.y+(end.y-last.y)*t)))}
                last=end
                if e.type == .closeSubpath { path.closeSubpath() }
            case .addCurveToPoint:
                let a=last,b=e.points[0],c=e.points[1],d=e.points[2]
                for i in 1...8 {let t=CGFloat(i)/8,u=1-t;path.addLine(to:map(CGPoint(x:u*u*u*a.x+3*u*u*t*b.x+3*u*t*t*c.x+t*t*t*d.x,y:u*u*u*a.y+3*u*u*t*b.y+3*u*t*t*c.y+t*t*t*d.y)))}
                last=d
            default:break
            }
        }
        return path
    }
    func nativeMaterialOutline(_ outline: CGPath, at progress: Double) -> CGPath {
        nativeMaterialOutline(outline,at:progress,mesh:points(at:progress))
    }
    /// A live pose shares the same points with its foreground mesh and all optics.
    func nativeMaterialOutline(_ outline: CGPath, at progress: Double, mesh: [CGPoint]) -> CGPath {
        if progress == 0 {
            var offset = CGAffineTransform(translationX:source.minX-viewport.minX,y:viewport.maxY-source.maxY)
            return outline.copy(using:&offset)!
        }
        func map(_ p:CGPoint)->CGPoint {
            let x=min(1,max(0,p.x/source.width))*CGFloat(columns-1)
            let y=min(1,max(0,p.y/source.height))*CGFloat(rows-1)
            let col=min(columns-2,Int(x)),row=min(rows-2,Int(y))
            let tx=x-CGFloat(col),ty=y-CGFloat(row)
            let a=mesh[row*columns+col],b=mesh[row*columns+col+1]
            let c=mesh[(row+1)*columns+col],d=mesh[(row+1)*columns+col+1]
            let px=(a.x+(b.x-a.x)*tx)*(1-ty)+(c.x+(d.x-c.x)*tx)*ty
            let py=(a.y+(b.y-a.y)*tx)*(1-ty)+(c.y+(d.y-c.y)*tx)*ty
            return CGPoint(x:px*viewport.width,y:py*viewport.height)
        }
        var sampled: [CGPoint] = [], last = CGPoint.zero, first = CGPoint.zero
        // Resolve mesh-row bends and actual screen-space curvature instead of
        // turning every straight edge and tiny template curve into dozens of
        // native Glass segments. The mesh and original contour stay unchanged.
        let cell = vertical ? source.height/CGFloat(rows-1) : source.width/CGFloat(columns-1)
        let tolerance = pixel/8
        @inline(__always) func segError(_ p:CGPoint,_ a:CGPoint,_ b:CGPoint,_ dx:CGFloat,_ dy:CGFloat,_ length:CGFloat) -> CGFloat {
            let t = length == 0 ? 0 : min(1,max(0,((p.x-a.x)*dx+(p.y-a.y)*dy)/length))
            return hypot(p.x-a.x-t*dx,p.y-a.y-t*dy)
        }
        func sample(_ point: (CGFloat) -> CGPoint) {
            func append(_ lo:CGFloat,_ hi:CGFloat,_ lp:CGPoint,_ hp:CGPoint,_ a:CGPoint,_ b:CGPoint,_ depth:Int) {
                let mid = (lo+hi)*0.5, q1 = (lo+mid)*0.5, q3 = (mid+hi)*0.5
                let l1 = point(q1), l2 = point(mid), l3 = point(q3)
                let m1 = map(l1), m2 = map(l2), m3 = map(l3)
                let dx = b.x-a.x, dy = b.y-a.y, length = dx*dx+dy*dy
                let error = max(segError(m1,a,b,dx,dy,length),max(segError(m2,a,b,dx,dy,length),segError(m3,a,b,dx,dy,length)))
                let v0 = vertical ? lp.y : lp.x, v1 = vertical ? l1.y : l1.x, v2 = vertical ? l2.y : l2.x
                let v3 = vertical ? l3.y : l3.x, v4 = vertical ? hp.y : hp.x
                let span = max(v0,max(v1,max(v2,max(v3,v4)))) - min(v0,min(v1,min(v2,min(v3,v4))))
                if depth < 12 && (error > tolerance || span > cell*0.5) {
                    append(lo,mid,lp,l2,a,m2,depth+1)
                    append(mid,hi,l2,hp,m2,b,depth+1)
                } else { sampled.append(b) }
            }
            let p0 = point(0), p1 = point(1)
            append(0,1,p0,p1,map(p0),map(p1),0)
        }
        outline.applyWithBlock { element in
            let e=element.pointee, p=e.points
            switch e.type {
            case .moveToPoint: first=p[0];last=p[0]; sampled.append(map(last))
            case .addLineToPoint:
                let start=last,end=p[0]
                sample { t in CGPoint(x:start.x+(end.x-start.x)*t,y:start.y+(end.y-start.y)*t) }
                last=end
            case .addCurveToPoint:
                let a=last,b=p[0],c=p[1],d=p[2]
                sample { t in
                    let u=1-t
                    return CGPoint(x:u*u*u*a.x+3*u*u*t*b.x+3*u*t*t*c.x+t*t*t*d.x,
                                   y:u*u*u*a.y+3*u*u*t*b.y+3*u*t*t*c.y+t*t*t*d.y)
                }
                last=d
            case .closeSubpath:
                let start=last,end=first
                sample { t in CGPoint(x:start.x+(end.x-start.x)*t,y:start.y+(end.y-start.y)*t) }
                last=end
            default: preconditionFailure("Unexpected rounded-rectangle element")
            }
        }
        // Collapsed source rows occupy a subpixel seam. Remove coincident points
        // before fitting tangent-continuous cubic segments through the samples.
        var points: [CGPoint] = []
        func distance(_ a: CGPoint,_ b: CGPoint) -> CGFloat { hypot(a.x-b.x,a.y-b.y) }
        for p in sampled where points.last.map({ distance($0,p) > pixel/2 }) ?? true { points.append(p) }
        if points.count > 2, distance(points[0],points.last!) < pixel/2 { points.removeLast() }
        guard points.count >= 3 else {
            let collapsed = CGMutablePath()
            if let first = sampled.first { collapsed.move(to:first) }
            for point in sampled.dropFirst() { collapsed.addLine(to:point) }
            collapsed.closeSubpath(); return collapsed
        }
        func tangent(_ i: Int) -> CGPoint {
            let p=points[i],a=points[(i+points.count-1)%points.count],b=points[(i+1)%points.count]
            let da=distance(a,p),db=distance(p,b)
            let x=(p.x-a.x)/da+(b.x-p.x)/db,y=(p.y-a.y)/da+(b.y-p.y)/db
            let length=hypot(x,y)
            if length < 0.000001 { return .zero }
            let amount=min(da,db)/length
            return CGPoint(x:x*amount,y:y*amount)
        }
        // Keep the fitted contour, but do not submit cubic commands for exact
        // straight spans. The tolerance only absorbs floating-point roundoff.
        func collinear(_ p:CGPoint, from a:CGPoint, to b:CGPoint) -> Bool {
            let x=(b.x-a.x)*(p.y-a.y), y=(b.y-a.y)*(p.x-a.x)
            return abs(x-y) <= 16*CGFloat.ulpOfOne*max(1,abs(x)+abs(y))
        }
        func onSegment(_ p:CGPoint, from a:CGPoint, to b:CGPoint) -> Bool {
            let x=b.x-a.x,y=b.y-a.y, projection=(p.x-a.x)*x+(p.y-a.y)*y
            return collinear(p,from:a,to:b) && projection >= 0 && projection <= x*x+y*y
        }
        let path=CGMutablePath();path.move(to:points[0])
        var lineStart=points[0], lineEnd: CGPoint?
        func flushLine() {
            if let end=lineEnd { path.addLine(to:end); lineEnd=nil }
        }
        for i in points.indices {
            let j=(i+1)%points.count,a=points[i],b=points[j],ta=tangent(i),tb=tangent(j)
            let c=CGPoint(x:a.x+ta.x/3,y:a.y+ta.y/3),d=CGPoint(x:b.x-tb.x/3,y:b.y-tb.y/3)
            if onSegment(c,from:a,to:b) && onSegment(d,from:a,to:b) {
                if lineEnd != nil && collinear(a,from:lineStart,to:b) &&
                    (a.x-lineStart.x)*(b.x-a.x)+(a.y-lineStart.y)*(b.y-a.y) >= 0 {
                    lineEnd=b
                } else {
                    flushLine();lineStart=a;lineEnd=b
                }
            } else {
                flushLine();path.addCurve(to:b,control1:c,control2:d)
            }
        }
        flushLine()
        path.closeSubpath()
        return path
    }
    func mesh(points b: [CGPoint]) -> AnyObject? {
        let a=from
        return a.withUnsafeBufferPointer { ap in b.withUnsafeBufferPointer { bp in
            GWMCreateLayerMesh(ap.baseAddress!,bp.baseAddress!,UInt(columns),UInt(rows)) as AnyObject?
        } }
    }
}
