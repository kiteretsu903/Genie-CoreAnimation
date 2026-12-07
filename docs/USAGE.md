# Integration guide

## Add the package

For a local checkout:

```swift
.package(path: "../Genie-CoreAnimation")
```

Add `GenieWarpMesh`, and add `GenieLiquidGlass` if you want the hybrid Liquid Glass backdrop, calibrated interior controls, and active-appearance hook:

```swift
.target(name: "YourApp", dependencies: ["GenieWarpMesh", "GenieLiquidGlass"])
```

## Play a Normal transition

Keep the effect alive for the duration of the animation, and call it on the main actor.

```swift
import AppKit
import GenieWarpMesh

@MainActor
final class SurfaceTransition {
    private let effect = GenieLayerEffect()

    func open(layer: CALayer, window: NSWindow,
              source: CGRect, viewport: CGRect, mouth: CGRect) {
        effect.failureHandler = {
            // Restore a normal visible surface if submission fails.
        }

        let started = effect.play(
            layer: layer,
            source: source,
            viewport: viewport,
            target: mouth,
            direction: .bottom,
            opening: true,
            duration: 0.5,
            backingScale: window.backingScaleFactor,
            screen: window.screen
        ) {
            // Opening has completed and the layer mesh is restored.
        }

        if !started {
            // Show the surface normally, or use a fallback transition.
        }
    }
}
```

`source`, `viewport` and `target` must share a **Cocoa bottom-left coordinate space**. The viewport maps the full animated layer bounds; source identifies the surface inside it. Both local coordinates and global screen coordinates work when used consistently. The [demo source](../Examples/GenieCADemo/main.swift) shows a local setup.

For closing, pass `opening: false`. Hide the surface in the completion before cancelling/resetting the collapsed mesh. The library does not order out or close the host window.

```swift
// Retarget an in-flight transition; the newest completion replaces the old one.
effect.reverse(opening: false) {
    // Hide the surface here.
}

// Remove the mesh and suppress pending completion callbacks.
effect.cancel()
```

Check both the return value of `play` and `failureHandler`. Respect the user’s Reduce Motion preference in the host application.

## Liquid Glass modes (`GenieLiquidGlass`, macOS 26+)

To keep smooth frame pacing on Liquid Glass without focus-loss gray-out or post-animation material crossfades, combine three pieces:

1. **Keep optical Glass active when unfocused:** Register `_hasActiveAppearance` once on your custom `NSWindow` or `NSPanel` subclass:

   ```swift
   import GenieLiquidGlass

   final class GlassWindow: NSWindow {
       var prefersActiveGlass = true
   }

   _ = GenieGlassAppearance.installActiveAppearance(on: GlassWindow.self) { window in
       window.prefersActiveGlass
   }
   ```

2. **Outer backdrop via `GenieNativeGlassBackdrop` + `liveMaterial`:** Place a `GenieNativeGlassBackdrop` in a sibling view behind the animated content plane, optionally place an exterior `liveShadowLayer` behind the backdrop, and pass a local top-left-origin `CGPath` card outline to `map`:

   ```swift
   let started = effect.play(
       layer: contentPlane.layer!,
       source: cardRectBottomLeft,
       viewport: viewportRect,
       target: mouthRect,
       direction: .bottom,
       opening: opening,
       timing: .standard, // or .gentleFast
       backingScale: window.backingScaleFactor,
       screen: window.screen,
       liveShadowLayer: shadowPlane.layer,
       liveMaterial: { [weak backdrop] map, visible in
           backdrop?.update(outline: map(cardOutline), visible: visible)
       }
   ) {
       // Completed
   }
   ```

3. **Interior controls & folders via `GenieCalibratedGlass`:** Avoid placing nested SwiftUI `.glassEffect` or `GlassEffectContainer` inside the warped content layer. Instead, render interior buttons, capsules, selection pills, and folder tiles directly with `GenieCalibratedGlass.button(...)`, `.selection(...)`, and `.folder(...)` in SwiftUI, paired with `GenieGlassInteraction.setHoverOpacity` / `setPressScale` for pure Core Animation hover and press spring feedback:

   ```swift
   GenieCalibratedGlass.folder(
       shape: RoundedRectangle(cornerRadius: 20, style: .continuous),
       shapeBounds: bounds,
       containerSize: bounds.size,
       dark: isDark,
       includeShadow: true
   )
   ```

   Because all interior glass controls use calibrated SDR SwiftUI shapes with zero live behind-window blur, `contentPlane.layer?.shouldRasterize = true` (`contentsFormat = .RGBA8Uint`, `preferredDynamicRange = .standard`) can be safely enabled during flight and turned off at settlement.

### Pure Native multi-plate comparison baseline (`update(outlines:visible:)`)

`GenieNativeGlassBackdrop` also exposes `update(outlines: [CGPath], visible: Bool)` to synchronize multiple interior native `.glassEffect(.regular)` outlines alongside the outer backdrop every frame via `liveMaterial` (`GenieCADemo --mode native-glass`). Real-world testing on **Apple M4** showed perceptible frame stutter when rebuilding multiple custom-path Liquid Glass SDFs every frame during Genie playback (higher-tier GPUs may handle this workload more smoothly). Using `GenieCalibratedGlass` for interior secondary surfaces eliminates that per-frame multi-SDF cost while keeping native `.glassEffect(.regular)` on the outer backdrop.

## Content, shadows and live blur

Ordinary content and its shadow can be rasterized together during motion. Use the display’s backing scale, then turn rasterization off after landing so text and controls return to normal live rendering.

For Normal mode’s `NSVisualEffectView`, keep the blur live in a sibling view behind the animated content layer. The demo uses `.withinWindow` blending to blur its wallpaper. Attach a `CAShapeLayer` mask and pass it as `backdropMask`, along with `materialInset` and `materialRadius`. Its outline follows the same sampled mesh and timing. Rasterizing native blur into the content mesh can produce incorrect results. Keep the backdrop out of the rasterized mesh.

## Private APIs

This implementation uses runtime-resolved private Core Animation mesh facilities, including `CAMeshTransform`, and optionally AppKit’s `_hasActiveAppearance` for `GenieGlassAppearance`. The original window backend uses `CGSSetWindowWarp`. Availability and method signatures are checked at runtime, but future macOS compatibility and App Store acceptance are not guaranteed.

This is an open-source approximation of the Genie effect. Apple does not provide this library or a public Genie animation preset.
