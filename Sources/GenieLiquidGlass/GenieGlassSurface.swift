import AppKit
import SwiftUI

/// Renders an exterior drop shadow strictly outside `shape` via destinationOut masking.
public struct GenieGlassExteriorShadow<S: Shape>: View {
    public let shape: S
    public let opacity: Double
    public let radius: CGFloat
    public let y: CGFloat

    public init(shape: S, opacity: Double, radius: CGFloat, y: CGFloat) {
        self.shape = shape
        self.opacity = opacity
        self.radius = radius
        self.y = y
    }

    public static func padding(opacity: Double, radius: CGFloat, y: CGFloat) -> CGFloat? {
        guard opacity > 0, opacity.isFinite,
              radius > 0, radius.isFinite,
              y.isFinite else {
            return nil
        }
        let pad = ceil(radius * 2 + abs(y))
        return pad.isFinite ? pad : nil
    }

    public var body: some View {
        if let pad = Self.padding(opacity: opacity, radius: radius, y: y) {
            shape.fill(Color.black)
                .shadow(color: Color.black.opacity(opacity), radius: radius, y: y)
                .overlay {
                    ZStack {
                        shape.fill(Color.black)
                        // Slight stroke clears the antialiased edge seam left by destinationOut.
                        shape.stroke(Color.black, lineWidth: 0.8)
                    }
                    .blendMode(.destinationOut)
                }
                .padding(pad)
                .compositingGroup()
                .padding(-pad)
        }
    }
}

enum GenieGlassVerticalSpan {
    static func normalized(shapeBounds: CGRect, containerSize: CGSize) -> (start: UnitPoint, end: UnitPoint)? {
        guard !shapeBounds.isNull, !shapeBounds.isEmpty,
              shapeBounds.minY.isFinite, shapeBounds.maxY.isFinite,
              containerSize.height > 0, containerSize.height.isFinite else {
            return nil
        }
        return (
            UnitPoint(x: 0.5, y: shapeBounds.minY / containerSize.height),
            UnitPoint(x: 0.5, y: shapeBounds.maxY / containerSize.height)
        )
    }
}

private struct GenieGlassOuterRim<S: Shape>: View {
    let shape: S
    let top: Double
    let side: Double
    let bottom: Double
    let shapeBounds: CGRect
    let containerSize: CGSize

    var body: some View {
        if top > 0 || side > 0 || bottom > 0,
           let span = GenieGlassVerticalSpan.normalized(shapeBounds: shapeBounds, containerSize: containerSize) {
            let sideStart = min(0.22, Double(16 / shapeBounds.height))
            let rimGradient = LinearGradient(
                stops: [
                    .init(color: .black.opacity(top), location: 0.00),
                    .init(color: .black.opacity(side), location: sideStart),
                    .init(color: .black.opacity(side), location: 1.0 - sideStart),
                    .init(color: .black.opacity(bottom), location: 1.00),
                ],
                startPoint: span.start,
                endPoint: span.end
            )
            shape.stroke(rimGradient, lineWidth: 1.0)
                .overlay { shape.fill(Color.black).blendMode(.destinationOut) }
                .compositingGroup()
        }
    }
}

public struct GenieGlassBevelProfile: Sendable {
    public let crestTop: Double
    public let crestBottom: Double
    public let crestWidth: CGFloat
    public let bloomTop: Double
    public let bloomBottom: Double
    public let bloomDepth: CGFloat

    public init(
        crestTop: Double,
        crestBottom: Double,
        crestWidth: CGFloat,
        bloomTop: Double,
        bloomBottom: Double,
        bloomDepth: CGFloat
    ) {
        self.crestTop = crestTop
        self.crestBottom = crestBottom
        self.crestWidth = crestWidth
        self.bloomTop = bloomTop
        self.bloomBottom = bloomBottom
        self.bloomDepth = bloomDepth
    }
}

private struct GenieGlassSoftBevel<S: Shape>: View {
    let shape: S
    let profile: GenieGlassBevelProfile
    let shapeBounds: CGRect
    let containerSize: CGSize

    var body: some View {
        if let span = GenieGlassVerticalSpan.normalized(shapeBounds: shapeBounds, containerSize: containerSize) {
            ZStack {
                if profile.bloomTop > 0 || profile.bloomBottom > 0, profile.bloomDepth > 0 {
                    let d = min(0.28, Double(profile.bloomDepth / shapeBounds.height))
                    let bloom = LinearGradient(
                        stops: [
                            .init(color: .white.opacity(profile.bloomTop), location: 0.00),
                            .init(color: .white.opacity(profile.bloomTop * 0.62), location: d * 0.25),
                            .init(color: .white.opacity(profile.bloomTop * 0.25), location: d * 0.55),
                            .init(color: .clear, location: d),
                            .init(color: .clear, location: 1.0 - d),
                            .init(color: .white.opacity(profile.bloomBottom * 0.25), location: 1.0 - d * 0.55),
                            .init(color: .white.opacity(profile.bloomBottom * 0.62), location: 1.0 - d * 0.25),
                            .init(color: .white.opacity(profile.bloomBottom), location: 1.00),
                        ],
                        startPoint: span.start,
                        endPoint: span.end
                    )
                    shape.fill(bloom)
                }
                if profile.crestWidth > 0, profile.crestTop > 0 || profile.crestBottom > 0 {
                    let roll = min(0.38, Double(28 / shapeBounds.height))
                    let crest = LinearGradient(
                        stops: [
                            .init(color: .white.opacity(profile.crestTop), location: 0.00),
                            .init(color: .white.opacity(profile.crestTop * 0.72), location: roll * (10.0 / 38.0)),
                            .init(color: .white.opacity(profile.crestTop * 0.22), location: roll * (24.0 / 38.0)),
                            .init(color: .clear, location: roll),
                            .init(color: .clear, location: 1.0 - roll),
                            .init(color: .white.opacity(profile.crestBottom * 0.22), location: 1.0 - roll * (24.0 / 38.0)),
                            .init(color: .white.opacity(profile.crestBottom * 0.72), location: 1.0 - roll * (10.0 / 38.0)),
                            .init(color: .white.opacity(profile.crestBottom), location: 1.00),
                        ],
                        startPoint: span.start,
                        endPoint: span.end
                    )
                    shape.stroke(crest, lineWidth: profile.crestWidth)
                        .clipShape(shape)
                }
            }
        }
    }
}

/// Calibrated SDR substitute for native active `.glassEffect(.regular)` inside a
/// Core Animation Genie mesh, matching its luminance, vertical-weighted outer hairline,
/// soft inner top/bottom glass bloom, surface-normal specular crest, and exterior shadow
/// without nested `GlassEffectContainer` SDF passes or settlement crossfades.
public struct GenieCalibratedGlass<S: Shape>: View {
    public let shape: S
    public let reduceTransparency: Bool
    public let fillWhite: Double
    public let fillOpacity: Double
    public let shapeBounds: CGRect
    public let containerSize: CGSize
    public let outerRimTop: Double
    public let outerRimSide: Double
    public let outerRimBottom: Double
    public let shadowOpacity: Double
    public let shadowRadius: CGFloat
    public let shadowY: CGFloat
    public let bevel: GenieGlassBevelProfile

    @Environment(\.accessibilityReduceTransparency) private var systemReduceTransparency

    public init(
        shape: S,
        reduceTransparency: Bool = false,
        fillWhite: Double,
        fillOpacity: Double,
        shapeBounds: CGRect,
        containerSize: CGSize,
        outerRimTop: Double = 0,
        outerRimSide: Double = 0,
        outerRimBottom: Double = 0,
        shadowOpacity: Double = 0,
        shadowRadius: CGFloat = 0,
        shadowY: CGFloat = 0,
        bevel: GenieGlassBevelProfile = .init(crestTop: 0, crestBottom: 0, crestWidth: 0, bloomTop: 0, bloomBottom: 0, bloomDepth: 0)
    ) {
        self.shape = shape
        self.reduceTransparency = reduceTransparency
        self.fillWhite = fillWhite
        self.fillOpacity = fillOpacity
        self.shapeBounds = shapeBounds
        self.containerSize = containerSize
        self.outerRimTop = outerRimTop
        self.outerRimSide = outerRimSide
        self.outerRimBottom = outerRimBottom
        self.shadowOpacity = shadowOpacity
        self.shadowRadius = shadowRadius
        self.shadowY = shadowY
        self.bevel = bevel
    }

    public var body: some View {
        if reduceTransparency || systemReduceTransparency {
            shape.fill(Color(nsColor: .controlBackgroundColor))
                .overlay(shape.stroke(Color.primary.opacity(0.18), lineWidth: 0.5))
        } else {
            ZStack {
                if GenieGlassVerticalSpan.normalized(shapeBounds: shapeBounds, containerSize: containerSize) != nil,
                   GenieGlassExteriorShadow<S>.padding(opacity: shadowOpacity, radius: shadowRadius, y: shadowY) != nil {
                    GenieGlassExteriorShadow(
                        shape: shape,
                        opacity: shadowOpacity,
                        radius: shadowRadius,
                        y: shadowY
                    )
                }
                if outerRimTop > 0 || outerRimSide > 0 || outerRimBottom > 0 {
                    GenieGlassOuterRim(
                        shape: shape,
                        top: outerRimTop,
                        side: outerRimSide,
                        bottom: outerRimBottom,
                        shapeBounds: shapeBounds,
                        containerSize: containerSize
                    )
                }
                if fillOpacity > 0 {
                    shape.fill(Color(white: fillWhite).opacity(fillOpacity))
                }
                GenieGlassSoftBevel(
                    shape: shape,
                    profile: bevel,
                    shapeBounds: shapeBounds,
                    containerSize: containerSize
                )
            }
        }
    }

    public static func button(
        shape: S,
        shapeBounds: CGRect,
        containerSize: CGSize,
        dark: Bool,
        reduceTransparency: Bool = false
    ) -> Self {
        let wide = shapeBounds.width > shapeBounds.height * 2
        let bevel: GenieGlassBevelProfile = wide
            ? (dark
                ? .init(crestTop: 0.165, crestBottom: 0.175, crestWidth: 1.85, bloomTop: 0.068, bloomBottom: 0.072, bloomDepth: 6.5)
                : .init(crestTop: 0.39, crestBottom: 0.41, crestWidth: 1.9, bloomTop: 0.135, bloomBottom: 0.145, bloomDepth: 6.5))
            : (dark
                ? .init(crestTop: 0.15, crestBottom: 0.14, crestWidth: 1.8, bloomTop: 0.055, bloomBottom: 0.055, bloomDepth: 6.0)
                : .init(crestTop: 0.42, crestBottom: 0.36, crestWidth: 1.8, bloomTop: 0.11, bloomBottom: 0.10, bloomDepth: 6.0))
        return Self(
            shape: shape,
            reduceTransparency: reduceTransparency,
            fillWhite: dark ? 0.525 : 0.968,
            fillOpacity: dark ? 0.334 : 0.433,
            shapeBounds: shapeBounds,
            containerSize: containerSize,
            outerRimTop: dark ? 0.00 : 0.10,
            outerRimSide: dark ? 0.28 : 0.28,
            outerRimBottom: dark ? 0.00 : 0.13,
            shadowOpacity: dark ? 0.024 : 0.022,
            shadowRadius: 6.5,
            shadowY: 4.0,
            bevel: bevel
        )
    }

    public static var folderShadowRadius: CGFloat { 14.5 }
    public static var folderShadowY: CGFloat { 7.0 }
    public static func folderShadowOpacity(dark: Bool) -> Double { dark ? 0.232 : 0.142 }

    public static func folder(
        shape: S,
        shapeBounds: CGRect,
        containerSize: CGSize,
        dark: Bool,
        reduceTransparency: Bool = false,
        includeShadow: Bool = false
    ) -> Self {
        let bevel: GenieGlassBevelProfile = dark
            ? .init(crestTop: 0.16, crestBottom: 0.10, crestWidth: 1.7, bloomTop: 0.055, bloomBottom: 0.045, bloomDepth: 7.5)
            : .init(crestTop: 0.38, crestBottom: 0.32, crestWidth: 1.8, bloomTop: 0.12, bloomBottom: 0.105, bloomDepth: 7.5)
        return Self(
            shape: shape,
            reduceTransparency: reduceTransparency,
            fillWhite: dark ? 0.425 : 0.995,
            fillOpacity: dark ? 0.345 : 0.465,
            shapeBounds: shapeBounds,
            containerSize: containerSize,
            outerRimTop: dark ? 0.00 : 0.09,
            outerRimSide: dark ? 0.36 : 0.34,
            outerRimBottom: dark ? 0.00 : 0.12,
            shadowOpacity: includeShadow ? folderShadowOpacity(dark: dark) : 0,
            shadowRadius: includeShadow ? folderShadowRadius : 0,
            shadowY: includeShadow ? folderShadowY : 0,
            bevel: bevel
        )
    }

    public static func selection(
        shape: S,
        shapeBounds: CGRect,
        containerSize: CGSize,
        dark: Bool,
        reduceTransparency: Bool = false
    ) -> Self {
        let bevel: GenieGlassBevelProfile = dark
            ? .init(crestTop: 0.135, crestBottom: 0.145, crestWidth: 1.8, bloomTop: 0.055, bloomBottom: 0.060, bloomDepth: 6.0)
            : .init(crestTop: 0.38, crestBottom: 0.40, crestWidth: 1.85, bloomTop: 0.120, bloomBottom: 0.130, bloomDepth: 6.0)
        return Self(
            shape: shape,
            reduceTransparency: reduceTransparency,
            fillWhite: dark ? 0.520 : 0.986,
            fillOpacity: dark ? 0.336 : 0.424,
            shapeBounds: shapeBounds,
            containerSize: containerSize,
            outerRimTop: dark ? 0.00 : 0.10,
            outerRimSide: 0.24,
            outerRimBottom: dark ? 0.00 : 0.12,
            shadowOpacity: dark ? 0.024 : 0.022,
            shadowRadius: 4.5,
            shadowY: 2.5,
            bevel: bevel
        )
    }
}

/// Core Animation hover and center-pivoted spring press feedback for calibrated SDR glass controls.
@MainActor public enum GenieGlassInteraction {
    public static let hoverAnimationKey = "genie-glass-hover"
    public static let pressAnimationKey = "genie-glass-press"
    public static let hoverEnterDuration: TimeInterval = 0.09
    public static let hoverExitDuration: TimeInterval = 0.15

    public static func setHoverOpacity(
        _ target: Float,
        on layer: CALayer,
        animated: Bool,
        reducedMotion: Bool = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    ) {
        let current = layer.presentation()?.opacity ?? layer.opacity
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.removeAnimation(forKey: hoverAnimationKey)
        layer.opacity = target
        if animated, !reducedMotion, abs(current - target) > 0.001 {
            let fade = CABasicAnimation(keyPath: "opacity")
            fade.fromValue = current
            fade.toValue = target
            fade.duration = target > current ? hoverEnterDuration : hoverExitDuration
            fade.timingFunction = CAMediaTimingFunction(name: .easeOut)
            layer.add(fade, forKey: hoverAnimationKey)
        }
        CATransaction.commit()
    }

    public static func pressTransform(scale: CGFloat, for layer: CALayer) -> CATransform3D {
        guard abs(scale - 1) > 0.0001 else { return CATransform3DIdentity }
        let dx = layer.bounds.width * (0.5 - layer.anchorPoint.x)
        let dy = layer.bounds.height * (0.5 - layer.anchorPoint.y)
        return CATransform3D(
            m11: scale, m12: 0, m13: 0, m14: 0,
            m21: 0, m22: scale, m23: 0, m24: 0,
            m31: 0, m32: 0, m33: 1, m34: 0,
            m41: dx * (1 - scale), m42: dy * (1 - scale), m43: 0, m44: 1
        )
    }

    public static func setPressScale(
        _ scale: CGFloat,
        on layer: CALayer,
        animated: Bool,
        reducedMotion: Bool = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    ) {
        let effective: CGFloat = reducedMotion ? 1 : scale
        let target = pressTransform(scale: effective, for: layer)
        let current = layer.presentation()?.transform ?? layer.transform
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        layer.removeAnimation(forKey: pressAnimationKey)
        layer.transform = target
        if animated, !reducedMotion, !CATransform3DEqualToTransform(current, target) {
            let spring = CASpringAnimation(keyPath: "transform")
            spring.mass = 1
            spring.stiffness = 520
            spring.damping = 28
            spring.initialVelocity = 0
            spring.fromValue = NSValue(caTransform3D: current)
            spring.toValue = NSValue(caTransform3D: target)
            spring.duration = spring.settlingDuration
            layer.add(spring, forKey: pressAnimationKey)
        }
        CATransaction.commit()
    }
}
