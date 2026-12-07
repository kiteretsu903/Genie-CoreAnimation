# Demo recording

`media/genie-ca-liquid-glass.mp4` and `media/genie-ca-live-blur.mp4` record the running AppKit demo over the bundled glacier background with built-in macOS app icons. Both keep live optical rendering outside the warped foreground mesh.

- **`media/genie-ca-liquid-glass.mp4` (macOS 26+ Liquid Glass mode):** Keeps the outer panel backdrop on live native `.glassEffect(.regular)` (kept active across focus loss via `_hasActiveAppearance`), with interior header capsules, buttons, and folder cards rendered in calibrated SDR glass (`GenieCalibratedGlass`). Shows Dark close/open, a mid-motion reversal, Light close/open, and interactive segment switching.
- **`media/genie-ca-live-blur.mp4` (Normal mode):** Uses an `NSVisualEffectView` (`.withinWindow`) behind the mesh with a synchronized `CAShapeLayer` outline mask.

Both clips are real ScreenCaptureKit window recordings, not pre-rendered illustrations. Capture timing depends on the display and system load; an encoded frame rate is not a runtime compositor performance guarantee.

## Included captures

### Liquid Glass (`media/genie-ca-liquid-glass.mp4`)

Exported as 1600 × 1200 at 60 fps (519 frames, 8.61 s) from a variable-frame-rate ScreenCaptureKit capture (`7.91 s` active span). The capture delivered **235 changed frames** with **0 encoder rejections**. Among sample intervals shorter than 50 ms (`227` intervals), the median interval was **16.83 ms** (~60 samples per second). Actual sample timestamps are preserved in [`media/genie-ca-liquid-glass-capture.json`](media/genie-ca-liquid-glass-capture.json).

### Normal (`media/genie-ca-live-blur.mp4`)

Exported as 1600 × 1200 at 60 fps from a variable-frame-rate ScreenCaptureKit recording. The capture delivered **163 changed frames** with **0 encoder rejections**. Among sample intervals shorter than 50 ms, the median interval was **16.61 ms** (~60 samples per second). Longer gaps include static holds. Export fills gaps by repeating frames without optical-flow interpolation. Actual timestamps are preserved in [`media/genie-ca-capture.json`](media/genie-ca-capture.json).

## Reproduce

Recording requires macOS 15.2+ and Swift (`--mode glass` requires macOS 26+). Use a new output directory:

```sh
scripts/record-demo.sh --mode glass /tmp/genie-glass-recording
```

Select the **Genie-CoreAnimation** window in the macOS sharing picker (or pass `--auto-window` in automated runs with Screen Recording permission). The recorder accepts only that demo window and writes `genie-native.mp4` plus `capture.json` with the actual captured sample timestamps.

To export the README video and poster from a capture:

```sh
ffmpeg -i /tmp/genie-glass-recording/genie-native.mp4 -vf fps=60 \
  -c:v libx264 -crf 18 -preset slow -pix_fmt yuv420p \
  -movflags +faststart -an docs/media/genie-ca-liquid-glass.mp4
ffmpeg -ss 1.02 -i /tmp/genie-glass-recording/genie-native.mp4 \
  -frames:v 1 -q:v 2 docs/media/genie-ca-liquid-glass-poster.jpg
```

For Normal mode, pass `--mode normal` (the default when calling `scripts/record-demo.sh <dir>`).

## GitHub presentation

The README uses linked posters because repository-relative MP4 files are not guaranteed to play inline in GitHub Markdown.
