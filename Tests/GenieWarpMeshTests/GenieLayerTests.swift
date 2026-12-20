import AppKit
import XCTest
@testable import GenieWarpMesh

final class GenieLayerTests: XCTestCase {
    @MainActor func testTrajectoryIsFiniteAndStartsAtIdentity() {
        let source = CGRect(x:100,y:120,width:640,height:440)
        for direction in [GenieDirection.bottom,.top,.left,.right] {
            let target: CGRect
            switch direction {
            case .bottom: target = CGRect(x:350,y:60,width:60,height:0.5)
            case .top: target = CGRect(x:350,y:580,width:60,height:0.5)
            case .left: target = CGRect(x:50,y:280,width:0.5,height:60)
            default: target = CGRect(x:780,y:280,width:0.5,height:60)
            }
            let reference = GenieEffect()
            let path = GenieLayerTrajectory(source:source,viewport:CGRect(x:0,y:0,width:800,height:600),
                target:target,direction:direction,corrected:reference.computeCorrectedFrame(sourceFrame:source,targetFrame:target,direction:direction),pixel:0.5,easing:reference.easingType)
            for (a,b) in zip(path.from,path.points(at:0)) {
                XCTAssertEqual(a.x,b.x,accuracy:0.000001); XCTAssertEqual(a.y,b.y,accuracy:0.000001)
            }
            for i in 0...120 {
                let points = path.points(at: Double(i) / 120)
                XCTAssertTrue(points.allSatisfy { $0.x.isFinite && $0.y.isFinite })
                XCTAssertEqual(points.count, path.from.count)
            }
        }
    }

    @MainActor func testOffCenterGenieOpensWithoutPullingTheRightEdgeBackIn() {
        let source = CGRect(x: 8, y: 10, width: 1064, height: 784)
        let target = CGRect(x: 232, y: 33.625, width: 46, height: 0.125)
        let trajectory = GenieLayerTrajectory(
            source: source, viewport: CGRect(x: 0, y: 0, width: 1080, height: 860),
            target: target, direction: .bottom,
            corrected: GenieEffect().computeCorrectedFrame(sourceFrame: source, targetFrame: target, direction: .bottom),
            pixel: 0.5, easing: .easeInOutQuart
        )
        let body = CGRect(origin: .zero, size: source.size).insetBy(dx: 32, dy: 32)
        let outline = CGPath(roundedRect: body, cornerWidth: 18, cornerHeight: 18, transform: nil)
        for glass in [false, true] {
            // Track the same screen scanlines as the panel passes through the neck.
            var furthest = [Int: CGFloat]()
            for frame in 8...16 {
                let p = 1 - Double(frame) / 30
                let mesh = trajectory.points(at: p)
                let path = glass
                    ? trajectory.nativeMaterialOutline(outline, at: p, mesh: mesh)
                    : trajectory.materialOutline(mesh: mesh, inset: 32, radius: 18)
                for y in stride(from: 630, through: 790, by: 20) {
                    var lo = target.midX, hi = source.maxX
                    XCTAssertTrue(path.contains(CGPoint(x: lo, y: CGFloat(y))))
                    while hi - lo > 0.05 {
                        let mid = (lo + hi) / 2
                        if path.contains(CGPoint(x: mid, y: CGFloat(y))) { lo = mid } else { hi = mid }
                    }
                    XCTAssertGreaterThanOrEqual(lo + trajectory.pixel, furthest[y] ?? lo,
                                                "glass=\(glass), frame=\(frame), y=\(y)")
                    furthest[y] = max(lo, furthest[y] ?? lo)
                }
            }
        }
    }

    @MainActor func testInvalidGeometryFailsWithoutStarting() {
        let effect = GenieLayerEffect()
        XCTAssertFalse(effect.play(layer:CALayer(),source:.zero,viewport:.zero,target:.zero,direction:.bottom,opening:true) {})
        XCTAssertFalse(effect.isAnimating)
        effect.cancel(); effect.cancel()
    }
    @MainActor func testReversalAndCancellationSuppressStaleCompletion() async throws {
        _ = NSApplication.shared
        try XCTSkipUnless(GenieLayerEffect.isAvailable,"Private mesh ABI unavailable")
        let panel = NSPanel(contentRect:CGRect(x:100,y:100,width:800,height:600),styleMask:.borderless,backing:.buffered,defer:false)
        let view = NSView(frame:CGRect(x:0,y:0,width:800,height:600)); view.wantsLayer = true
        panel.contentView = view; panel.orderFrontRegardless()
        let effect = GenieLayerEffect(); defer { effect.cancel(); panel.orderOut(nil) }
        var stale = 0, finished = 0
        XCTAssertTrue(effect.play(layer:view.layer!,source:CGRect(x:80,y:100,width:640,height:440),viewport:view.bounds,
            target:CGRect(x:350,y:40,width:60,height:0.5),direction:.bottom,opening:true,duration:0.3) { stale += 1 })
        try await Task.sleep(nanoseconds:80_000_000)
        XCTAssertTrue(effect.reverse(opening:false,duration:0.3) { finished += 1 })
        try await Task.sleep(nanoseconds:400_000_000)
        XCTAssertEqual(stale,0); XCTAssertEqual(finished,1); XCTAssertFalse(effect.isAnimating)
        XCTAssertTrue(effect.play(layer:view.layer!,source:CGRect(x:80,y:100,width:640,height:440),viewport:view.bounds,
            target:CGRect(x:350,y:40,width:60,height:0.5),direction:.bottom,opening:true,duration:0.3) { stale += 1 })
        effect.cancel()
        try await Task.sleep(nanoseconds:350_000_000)
        XCTAssertEqual(stale,0); XCTAssertFalse(effect.isAnimating)
    }

    @MainActor func testTimingProfileAndNativeMaterialOutline() {
        XCTAssertEqual(GenieTimingProfile.standard.value(0), 0, accuracy: 0.0001)
        XCTAssertEqual(GenieTimingProfile.standard.value(1), 1, accuracy: 0.0001)
        XCTAssertEqual(GenieTimingProfile.gentleFast.value(0), 0, accuracy: 0.0001)
        XCTAssertEqual(GenieTimingProfile.gentleFast.value(1), 1, accuracy: 0.0001)
        var prev = 0.0
        for i in 1...100 {
            let v = GenieTimingProfile.gentleFast.value(Double(i) / 100.0)
            XCTAssertGreaterThanOrEqual(v, prev)
            prev = v
        }

        let source = CGRect(x: 80, y: 120, width: 640, height: 340)
        let viewport = CGRect(x: 0, y: 0, width: 800, height: 600)
        let target = CGRect(x: 360, y: 40, width: 80, height: 0.5)
        let reference = GenieEffect()
        let path = GenieLayerTrajectory(
            source: source,
            viewport: viewport,
            target: target,
            direction: .bottom,
            corrected: reference.computeCorrectedFrame(sourceFrame: source, targetFrame: target, direction: .bottom),
            pixel: 0.5,
            easing: reference.easingType
        )
        let cardOutline = CGPath(roundedRect: CGRect(origin: .zero, size: source.size), cornerWidth: 24, cornerHeight: 24, transform: nil)
        let atZero = path.nativeMaterialOutline(cardOutline, at: 0)
        XCTAssertEqual(atZero.boundingBoxOfPath.minX, source.minX - viewport.minX, accuracy: 0.001)
        XCTAssertEqual(atZero.boundingBoxOfPath.minY, viewport.maxY - source.maxY, accuracy: 0.001)
        XCTAssertEqual(atZero.boundingBoxOfPath.width, source.width, accuracy: 0.001)
        XCTAssertEqual(atZero.boundingBoxOfPath.height, source.height, accuracy: 0.001)

        for i in 1...20 {
            let mapped = path.nativeMaterialOutline(cardOutline, at: Double(i) / 20.0)
            XCTAssertFalse(mapped.isEmpty)
            XCTAssertTrue(mapped.boundingBoxOfPath.width.isFinite && mapped.boundingBoxOfPath.height.isFinite)
        }
    }

    @MainActor func testLiveMaterialCallbackAndReversal() async throws {
        _ = NSApplication.shared
        try XCTSkipUnless(GenieLayerEffect.isAvailable, "Private mesh ABI unavailable")
        let panel = NSPanel(contentRect: CGRect(x: 100, y: 100, width: 800, height: 600), styleMask: .borderless, backing: .buffered, defer: false)
        let view = NSView(frame: CGRect(x: 0, y: 0, width: 800, height: 600))
        view.wantsLayer = true
        panel.contentView = view
        panel.orderFrontRegardless()
        let effect = GenieLayerEffect()
        defer { effect.cancel(); panel.orderOut(nil) }

        let source = CGRect(x: 80, y: 120, width: 640, height: 340)
        let outline = CGPath(roundedRect: CGRect(origin: .zero, size: source.size), cornerWidth: 24, cornerHeight: 24, transform: nil)
        var liveCalls = 0
        var lastVisible = false
        var stale = 0, finished = 0

        XCTAssertTrue(effect.play(
            layer: view.layer!,
            source: source,
            viewport: view.bounds,
            target: CGRect(x: 360, y: 40, width: 80, height: 0.5),
            direction: .bottom,
            opening: true,
            duration: 0.3,
            screen: panel.screen ?? NSScreen.main,
            liveMaterial: { map, visible in
                liveCalls += 1
                lastVisible = visible
                _ = map(outline)
            }
        ) {
            stale += 1
        })

        try await Task.sleep(nanoseconds: 90_000_000)
        XCTAssertGreaterThan(liveCalls, 0)
        XCTAssertTrue(effect.reverse(opening: false, duration: 0.3) { finished += 1 })
        try await Task.sleep(nanoseconds: 450_000_000)
        XCTAssertEqual(stale, 0)
        XCTAssertEqual(finished, 1)
        XCTAssertFalse(effect.isAnimating)
        XCTAssertFalse(lastVisible)
    }
}
