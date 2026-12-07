#!/bin/bash
set -euo pipefail
project_root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$project_root"

mode="normal"
extra_args=()
output_dir=""

while [ "$#" -gt 0 ]; do
    case "$1" in
        --mode)
            mode="${2:?missing value for --mode}"
            shift 2
            ;;
        --auto-window)
            extra_args+=("--auto-window")
            shift
            ;;
        -*)
            echo "Unknown option: $1" >&2
            exit 1
            ;;
        *)
            if [ -n "$output_dir" ]; then
                echo 'Usage: scripts/record-demo.sh [--mode normal|glass|native-glass] [--auto-window] <new-output-directory>' >&2
                exit 1
            fi
            output_dir="$1"
            shift
            ;;
    esac
done

if [ -z "$output_dir" ]; then
    echo 'Usage: scripts/record-demo.sh [--mode normal|glass|native-glass] [--auto-window] <new-output-directory>' >&2
    exit 1
fi

mkdir -p "$output_dir"
capture_output="$(cd "$output_dir" && pwd)"
if [ -e "$capture_output/genie-native.mp4" ]; then
    echo 'Use a new output directory; an existing recording will not be overwritten.' >&2
    exit 1
fi

swift build --disable-sandbox -c release --product GenieCADemo
binary_dir="$(swift build --disable-sandbox -c release --show-bin-path)"
capture_root="$(mktemp -d "${TMPDIR:-/tmp}/genie-demo.XXXXXX")"
demo_app="$capture_root/Genie-CoreAnimation Demo.app"
mkdir -p "$demo_app/Contents/MacOS" "$demo_app/Contents/Resources"
cp "$binary_dir/GenieCADemo" "$demo_app/Contents/MacOS/GenieCADemo"
cp -R "$binary_dir/GenieWarpMesh_GenieCADemo.bundle" "$demo_app/Contents/Resources/"
cat > "$demo_app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>org.geniecoreanimation.demo</string>
<key>CFBundleName</key><string>Genie-CoreAnimation Demo</string>
<key>CFBundleExecutable</key><string>GenieCADemo</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
codesign --force --sign - "$demo_app"
if printf '%s\n' "${extra_args[@]+"${extra_args[@]}"}" | grep -qx -- '--auto-window'; then
    "$demo_app/Contents/MacOS/GenieCADemo" --mode "$mode" --record "$capture_output" "${extra_args[@]}" >"$capture_output/recording.log" 2>"$capture_output/recording.err"
else
    echo "Mode: $mode — Select only the Genie-CoreAnimation window in the system recording picker if prompted."
    open -n -W --stdout "$capture_output/recording.log" --stderr "$capture_output/recording.err" "$demo_app" --args --mode "$mode" --record "$capture_output" "${extra_args[@]}"
fi
cat "$capture_output/recording.log"
test -s "$capture_output/genie-native.mp4"
test -s "$capture_output/capture.json"
