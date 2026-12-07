# Genie-CoreAnimation

Core Animation Genie transitions for macOS layers (open, close, mid-motion reversal) with **Normal**, **Hybrid Liquid Glass**, and **Pure Native Liquid Glass** modes. Built on [usagimaru’s GenieWarpMesh](https://github.com/usagimaru/GenieWarpMesh).

## Hybrid Liquid Glass (macOS 26+, Recommended)

https://github.com/user-attachments/assets/0f99e2e3-f6bf-4ac5-83ab-bc49da7005eb

60 fps · Native outer `.glassEffect` + calibrated SDR interior glass · Dark & Light · Mid-motion reversal

Solves two macOS Liquid Glass issues:
- **Stays active when unfocused:** Private `_hasActiveAppearance` hook (`GenieGlassAppearance`) prevents native `.glassEffect` from turning gray on focus loss.
- **Smooth animation without crossfades:** Keeps live `.glassEffect(.regular)` on the outer backdrop only (`GenieNativeGlassBackdrop` + `liveMaterial`), while interior controls and folder cards use calibrated SDR glass (`GenieCalibratedGlass`, ~95% visual match to native Glass) with zero nested SDF rebuilds.

## Normal Mode (macOS 14+)

https://github.com/user-attachments/assets/54fe4025-6b50-47c9-b723-90f4ef5f1a61

60 fps · Live `NSVisualEffectView` blur · Precomputed `CAMeshTransform` keyframes

## Modes

| Mode | Flag | macOS | How it renders | Notes |
| --- | --- | --- | --- | --- |
| **Normal** | `--mode normal` | 14+ | `NSVisualEffectView` + `CAShapeLayer` mask + CA mesh keyframes | Smooth pure-CA baseline |
| **Hybrid Liquid Glass** | `--mode glass` | 26+ | Native `.glassEffect` outer plate + `_hasActiveAppearance` + calibrated SDR interior glass | **Recommended:** smooth, zero runtime handoff |
| **Pure Native Liquid Glass** | `--mode native-glass` | 26+ | Native `.glassEffect` on outer plate + all 6 interior plates via `liveMaterial` + `_hasActiveAppearance` | Runnable baseline; stuttered on **Apple M4** (higher-tier GPUs may run smoothly) |

## Try it

```sh
swift run -c release GenieCADemo              # defaults to Hybrid Glass on macOS 26+
swift run -c release GenieCADemo --mode normal
swift run -c release GenieCADemo --mode native-glass
swift test -c release
```

All switches are built into the demo window: **Normal / Hybrid Glass / Native Glass**, **Dark / Light**, **0.5s / 0.4s Fast**, **Bottom / Top / Left / Right**, **Active Unfocused**, and **Reduce Transparency**.

## Use in your app

```swift
.package(path: "../Genie-CoreAnimation")

.target(name: "YourApp", dependencies: ["GenieWarpMesh", "GenieLiquidGlass"])
```

- `GenieWarpMesh`: `GenieLayerEffect` (CA keyframes + `liveMaterial`), `GenieTimingProfile`, legacy `GenieEffect`.
- `GenieLiquidGlass`: `GenieGlassAppearance`, `GenieNativeGlassBackdrop`, `GenieCalibratedGlass`, `GenieGlassInteraction`.

Docs: [Integration guide](docs/USAGE.md) · [Demo source](Examples/GenieCADemo/main.swift) · [Recording notes](docs/VIDEO.md)

## Compatibility

macOS 14+ · Swift 5.9+ (native `.glassEffect` requires macOS 26+ runtime & SDK; older systems fall back to Normal mode while `GenieCalibratedGlass` stays available). Uses runtime-checked private APIs (`CAMeshTransform`, `_hasActiveAppearance`, legacy `CGSSetWindowWarp`); future OS compatibility and App Store acceptance are not guaranteed.

## Credits

Built on [usagimaru’s GenieWarpMesh](https://github.com/usagimaru/GenieWarpMesh) ([MIT](LICENSE)) and [Bartosz Ciechanowski’s mesh-transform article](https://ciechanow.ski/mesh-transforms/). Original docs: [English](UPSTREAM_README.md) · [Japanese](README_ja.md).
