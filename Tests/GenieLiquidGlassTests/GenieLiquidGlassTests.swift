import AppKit
import GenieLiquidGlass
import GenieWarpMesh
import SwiftUI
import XCTest

private final class ActiveAppearanceTestWindow: NSWindow {
    var forceActiveGlass = true
}

final class GenieLiquidGlassTests: XCTestCase {
    @MainActor func testCalibratedGlassPresetsRenderInDarkLightAndReducedTransparency() {
        _ = NSApplication.shared
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        let size = CGSize(width: 140, height: 48)
        let rect = CGRect(origin: .zero, size: size)
        let variants: [(String, GenieCalibratedGlass<RoundedRectangle>, Bool)] = [
            ("button-dark", .button(shape: shape, shapeBounds: rect, containerSize: size, dark: true), true),
            ("button-light", .button(shape: shape, shapeBounds: rect, containerSize: size, dark: false), false),
            ("folder-dark", .folder(shape: shape, shapeBounds: rect, containerSize: size, dark: true, includeShadow: true), true),
            ("folder-light", .folder(shape: shape, shapeBounds: rect, containerSize: size, dark: false, includeShadow: true), false),
            ("selection-dark", .selection(shape: shape, shapeBounds: rect, containerSize: size, dark: true), true),
            ("reduced-transparency", .button(shape: shape, shapeBounds: rect, containerSize: size, dark: true, reduceTransparency: true), true),
        ]
        for (name, view, dark) in variants {
            let renderer = ImageRenderer(
                content: view
                    .frame(width: size.width, height: size.height)
                    .padding(16)
                    .environment(\.colorScheme, dark ? .dark : .light)
            )
            renderer.scale = 2
            XCTAssertNotNil(renderer.cgImage, "Expected rendered image for \(name)")
        }
    }

    @MainActor func testPressTransformPreservesLayerCenterAndHonorsReducedMotion() {
        let layer = CALayer()
        layer.bounds = CGRect(x: 0, y: 0, width: 120, height: 36)
        layer.position = CGPoint(x: 100, y: 100)
        layer.anchorPoint = CGPoint(x: 0, y: 0)

        let centerBefore = CGPoint(x: layer.bounds.midX, y: layer.bounds.midY)
        let xform = GenieGlassInteraction.pressTransform(scale: 0.97, for: layer)
        let affine = CATransform3DGetAffineTransform(xform)
        let centerAfter = centerBefore.applying(affine)
        XCTAssertEqual(centerAfter.x, centerBefore.x, accuracy: 0.001)
        XCTAssertEqual(centerAfter.y, centerBefore.y, accuracy: 0.001)

        GenieGlassInteraction.setPressScale(0.97, on: layer, animated: false, reducedMotion: true)
        XCTAssertTrue(CATransform3DIsIdentity(layer.transform))

        GenieGlassInteraction.setPressScale(0.97, on: layer, animated: false, reducedMotion: false)
        XCTAssertEqual(layer.transform.m11, 0.97, accuracy: 0.0001)
    }

    @MainActor func testInstallActiveAppearanceOverridesWindowSelectorOnMacOS26() throws {
        _ = NSApplication.shared
        guard #available(macOS 26.0, *) else {
            throw XCTSkip("Requires macOS 26+ AppKit _hasActiveAppearance")
        }
        let installed = GenieGlassAppearance.installActiveAppearance(on: ActiveAppearanceTestWindow.self) {
            $0.forceActiveGlass
        }
        XCTAssertTrue(installed)
        // Idempotent repeat install returns true without reinstalling.
        XCTAssertTrue(GenieGlassAppearance.installActiveAppearance(on: ActiveAppearanceTestWindow.self) { $0.forceActiveGlass })

        let window = ActiveAppearanceTestWindow(
            contentRect: NSRect(x: 0, y: 0, width: 200, height: 120),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        defer { window.close() }
        let selector = NSSelectorFromString("_hasActiveAppearance")
        XCTAssertTrue(window.responds(to: selector))
        let method = class_getInstanceMethod(ActiveAppearanceTestWindow.self, selector)!
        typealias IMPFn = @convention(c) (AnyObject, Selector) -> ObjCBool
        let imp = unsafeBitCast(method_getImplementation(method), to: IMPFn.self)

        window.forceActiveGlass = true
        XCTAssertTrue(imp(window, selector).boolValue)

        window.forceActiveGlass = false
        XCTAssertFalse(imp(window, selector).boolValue)
    }

    @MainActor func testNativeGlassBackdropAcceptsMultipleOutlines() {
        _ = NSApplication.shared
        let backdrop = GenieNativeGlassBackdrop(frame: CGRect(x: 0, y: 0, width: 800, height: 600))
        let outer = CGPath(roundedRect: CGRect(x: 80, y: 132, width: 640, height: 356), cornerWidth: 24, cornerHeight: 24, transform: nil)
        let inner1 = CGPath(roundedRect: CGRect(x: 102, y: 152, width: 224, height: 34), cornerWidth: 17, cornerHeight: 17, transform: nil)
        let inner2 = CGPath(roundedRect: CGRect(x: 360, y: 152, width: 228, height: 34), cornerWidth: 17, cornerHeight: 17, transform: nil)
        backdrop.update(outlines: [outer, inner1, inner2], visible: true)
        XCTAssertFalse(backdrop.isHidden)
        backdrop.update(outlines: [], visible: false)
        XCTAssertTrue(backdrop.isHidden)
    }
}
