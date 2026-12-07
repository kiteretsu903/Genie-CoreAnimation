# Genie-CoreAnimation

Genie-style transitions for macOS layers, with opening, closing, mid-animation reversal, and three optical modes (**Normal**, **Hybrid Liquid Glass**, and **Pure Native Liquid Glass**). Built on [usagimaru’s GenieWarpMesh](https://github.com/usagimaru/GenieWarpMesh).

## Modes

`Genie-CoreAnimation` supports three rendering modes in the libraries (`GenieWarpMesh` + `GenieLiquidGlass`) and `GenieCADemo`:

1. **Normal (`--mode normal`, macOS 14+):** Precomputed `CAMeshTransform` keyframes deform the foreground layer while a synchronized `CAShapeLayer` mask shapes a sibling `NSVisualEffectView` live blur backdrop.
2. **Hybrid Liquid Glass (`--mode glass`, Recommended, macOS 26+):** Solves two macOS Liquid Glass pain points during Genie playback and panel usage:
   - **No gray-out on focus loss:** Uses the runtime-checked private AppKit hook `_hasActiveAppearance` (`GenieGlassAppearance`) so native `.glassEffect` stays optically active even when the window or non-activating panel is unfocused.
   - **Smooth animation without post-settle crossfades:** Keeps only the outer panel backdrop on live `.glassEffect(.regular)` (synced via `GenieLayerEffect` `liveMaterial` and `GenieNativeGlassBackdrop`), while interior capsules, segmented controls, circular buttons, and folder cards use calibrated SDR glass (`GenieCalibratedGlass`, calibrated to ~95% visual match with active native `.glassEffect(.regular)`), eliminating nested `GlassEffectContainer` SDF passes inside the mesh and avoiding runtime material swaps.
3. **Pure Native Liquid Glass (`--mode native-glass`, macOS 26+, comparison baseline):** Our best-tuned all-native Liquid Glass path with zero SDR substitution (`GenieNativeGlassBackdrop.update(outlines:visible:)` synchronizes the outer backdrop and all 6 interior `.glassEffect(.regular)` control/folder plates every frame alongside `_hasActiveAppearance`). Real-world testing on **Apple M4** showed perceptible stutter when rebuilding multiple custom-path SDFs every frame (higher-tier GPUs may handle it more smoothly), which directly motivated the calibrated SDR interior glass in **Hybrid Liquid Glass** mode. Kept as an in-app runnable baseline for side-by-side GPU/smoothness comparison (no separate video).

## Hybrid Liquid Glass Demo (macOS 26+)

https://github.com/user-attachments/assets/0f99e2e3-f6bf-4ac5-83ab-bc49da7005eb

60 fps video · Native outer `.glassEffect` + calibrated interior glass · Dark & Light modes · Mid-motion reversal

```sh
swift run -c release GenieCADemo --mode glass
```

## Normal Mode Demo (macOS 14+)

https://github.com/user-attachments/assets/54fe4025-6b50-47c9-b723-90f4ef5f1a61

60 fps video · Live `NSVisualEffectView` blur · 0.5-second transitions

```sh
swift run -c release GenieCADemo --mode normal
```

To compare the all-native multi-SDF baseline on your Mac:

```sh
swift run -c release GenieCADemo --mode native-glass
```

Click **Toggle Genie** to open, close, or reverse the animation. All interactive switches are built directly into the demo window: **Normal / Hybrid Glass / Native Glass**, **Dark / Light**, **0.5s / 0.4s Fast** timing, **Bottom / Top / Left / Right** Genie direction, **Active Unfocused** (`_hasActiveAppearance`), and **Reduce Transparency**.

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

Requires macOS 14+ and Swift 5.9+ (hybrid and pure native Liquid Glass require macOS 26+ at runtime and Xcode/macOS 26+ SDK to compile `.glassEffect`; older macOS / SDKs fall back cleanly to Normal mode while `GenieCalibratedGlass` remains available).

Uses private APIs, including `CAMeshTransform` (plus `CGSSetWindowWarp` in the legacy `GenieEffect` path) and AppKit’s `_hasActiveAppearance`, all with runtime availability and signature checks. Future macOS compatibility and App Store acceptance are not guaranteed. Handle playback failure and Reduce Motion in your app.

## Credits

Thank you to [usagimaru](https://github.com/usagimaru) for the original [GenieWarpMesh](https://github.com/usagimaru/GenieWarpMesh) implementation and geometry. Its history, copyright notice, and [MIT license](LICENSE) are preserved. [Bartosz Ciechanowski’s mesh-transform article](https://ciechanow.ski/mesh-transforms/) informed the runtime bridge.

Original documentation: [English](UPSTREAM_README.md) · [Japanese](README_ja.md)
