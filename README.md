# Genie-CoreAnimation

Genie-style transitions for macOS layers, with opening, closing, mid-animation reversal, and two optical modes (**Normal** and **Liquid Glass**). Built on [usagimaru’s GenieWarpMesh](https://github.com/usagimaru/GenieWarpMesh).

## Modes

`Genie-CoreAnimation` supports two rendering modes in both the libraries (`GenieWarpMesh` + `GenieLiquidGlass`) and `GenieCADemo`:

1. **Normal (`NSVisualEffectView` + Pure Core Animation):** Precomputed `CAMeshTransform` keyframes deform the foreground layer while a synchronized `CAShapeLayer` mask shapes a sibling `NSVisualEffectView` live blur backdrop (macOS 14+).
2. **Liquid Glass (Hybrid Native + Calibrated SDR Glass, macOS 26+):** Solves two macOS Liquid Glass pain points during Genie playback and panel usage:
   - **No gray-out on focus loss:** Uses the runtime-checked private AppKit hook `_hasActiveAppearance` (`GenieGlassAppearance`) so native `.glassEffect` stays optically active even when the window or non-activating panel is unfocused.
   - **Smooth 60/120 Hz animation without post-settle crossfades:** Keeps only the outer panel backdrop on live `.glassEffect(.regular)` (synced to each mesh step via `GenieLayerEffect` `liveMaterial` and `GenieNativeGlassBackdrop`), while interior capsules, segmented controls, circular buttons, and folder cards use calibrated SDR glass (`GenieCalibratedGlass`, calibrated to ~95% visual parity with active native `.glassEffect(.regular)`), eliminating nested `GlassEffectContainer` SDF passes inside the mesh and avoiding runtime material swaps.

## Liquid Glass Demo (macOS 26+)

[![Genie Liquid Glass demo](docs/media/genie-ca-liquid-glass-poster.jpg)](docs/media/genie-ca-liquid-glass.mp4)

**[Watch the Liquid Glass demo →](docs/media/genie-ca-liquid-glass.mp4)** · 60 fps video · Native outer `.glassEffect` + calibrated interior glass · Dark & Light modes · Mid-motion reversal

```sh
swift run -c release GenieCADemo --mode glass
```

## Normal Mode Demo (macOS 14+)

https://github.com/user-attachments/assets/54fe4025-6b50-47c9-b723-90f4ef5f1a61

60 fps video · Live `NSVisualEffectView` blur · 0.5-second transitions

```sh
swift run -c release GenieCADemo --mode normal
```

Click **Toggle Genie** to open, close, or reverse the animation. Use the in-window controls to switch between **Normal** and **Liquid Glass**, toggle **Dark / Light** appearance, or test **Keep Glass Active Unfocused** against another window.

```sh
swift test -c release
```

## Use in your app

Add the local package and choose `GenieWarpMesh` (Core Animation mesh transitions) and optionally `GenieLiquidGlass` (hybrid Liquid Glass backdrop, calibrated interior glass, CA hover/press physics, and focus-loss override):

```swift
.package(path: "../Genie-CoreAnimation")

.target(name: "YourApp", dependencies: ["GenieWarpMesh", "GenieLiquidGlass"])
```

- `GenieLayerEffect` plays Core Animation mesh keyframes for Normal mode or drives per-frame `CADisplayLink` optical outline updates via `liveMaterial` for Liquid Glass. The original window-based `GenieEffect` is also available.
- `GenieGlassAppearance`, `GenieNativeGlassBackdrop`, `GenieCalibratedGlass`, and `GenieGlassInteraction` make up the `GenieLiquidGlass` module.

See the [integration guide](docs/USAGE.md), [AppKit demo](Examples/GenieCADemo/main.swift), and [recording notes](docs/VIDEO.md).

## Compatibility

Requires macOS 14+ and Swift 5.9+ (hybrid native Liquid Glass requires macOS 26+ at runtime and Xcode/macOS 26+ SDK to compile `.glassEffect`; older macOS / SDKs fall back cleanly to Normal mode while `GenieCalibratedGlass` remains available).

Uses private APIs, including `CAMeshTransform` (plus `CGSSetWindowWarp` in the legacy `GenieEffect` path) and AppKit’s `_hasActiveAppearance`, all with runtime availability and signature checks. Future macOS compatibility and App Store acceptance are not guaranteed. Handle playback failure and Reduce Motion in your app.

## Credits

Thank you to [usagimaru](https://github.com/usagimaru) for the original [GenieWarpMesh](https://github.com/usagimaru/GenieWarpMesh) implementation and geometry. Its history, copyright notice, and [MIT license](LICENSE) are preserved. [Bartosz Ciechanowski’s mesh-transform article](https://ciechanow.ski/mesh-transforms/) informed the runtime bridge.

Original documentation: [English](UPSTREAM_README.md) · [Japanese](README_ja.md)
