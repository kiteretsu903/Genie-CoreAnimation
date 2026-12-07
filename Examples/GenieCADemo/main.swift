import AppKit
import GenieLiquidGlass
import GenieWarpMesh
import SwiftUI

enum DemoMode: String {
    case normal
    case glass
    case nativeGlass = "native-glass"

    var displayName: String {
        switch self {
        case .normal: return "Normal"
        case .glass: return "Hybrid Glass"
        case .nativeGlass: return "Native Glass"
        }
    }

    var usesGlass: Bool { self != .normal }
}

enum DemoAppearance: String {
    case dark
    case light

    var displayName: String {
        switch self {
        case .dark: return "Dark"
        case .light: return "Light"
        }
    }

    var nsAppearance: NSAppearance? {
        NSAppearance(named: self == .dark ? .darkAqua : .aqua)
    }

    var colorScheme: ColorScheme {
        self == .dark ? .dark : .light
    }
}

final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}

final class DemoWindow: NSWindow {
    var prefersActiveGlass = true
}

@MainActor
private final class HeaderState: ObservableObject {
    @Published var mode: DemoMode = .glass
    @Published var isDark = true
    @Published var reduceTransparency = false
    @Published var selectedSegment = 0
}

private struct CalibratedHeaderBar: View {
    @ObservedObject var state: HeaderState
    var onAction: (Int) -> Void

    private let segments = ["Apps", "Categories", "List"]

    var body: some View {
        HStack(spacing: 0) {
            searchPill
                .frame(width: 224, height: 34)
            Color.clear.frame(width: 34, height: 1)
            modePicker
                .frame(width: 228, height: 34)
            Color.clear.frame(width: 34, height: 1)
            HStack(spacing: 8) {
                circleButton(symbol: "square.grid.2x2", tag: 10)
                circleButton(symbol: "gearshape", tag: 11)
            }
        }
        .padding(.horizontal, 22)
        .frame(width: 640, height: 34)
        .environment(\.colorScheme, state.isDark ? .dark : .light)
    }

    @ViewBuilder
    private var searchPill: some View {
        let size = CGSize(width: 224, height: 34)
        let bounds = CGRect(origin: .zero, size: size)
        ZStack(alignment: .leading) {
            plateBackground(shape: Capsule(), bounds: bounds, size: size)
            HStack(spacing: 7) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(.secondary)
                Text("Search apps...")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)
        }
    }

    @ViewBuilder
    private var modePicker: some View {
        let size = CGSize(width: 228, height: 34)
        let bounds = CGRect(origin: .zero, size: size)
        let segW: CGFloat = (size.width - 8) / 3
        let segSize = CGSize(width: segW, height: 28)
        ZStack(alignment: .leading) {
            plateBackground(shape: Capsule(), bounds: bounds, size: size)
            HStack(spacing: 2) {
                ForEach(Array(segments.enumerated()), id: \.offset) { index, title in
                    Button {
                        state.selectedSegment = index
                        onAction(index)
                    } label: {
                        ZStack {
                            if state.selectedSegment == index {
                                if state.mode == .glass {
                                    GenieCalibratedGlass.selection(
                                        shape: Capsule(),
                                        shapeBounds: CGRect(origin: .zero, size: segSize),
                                        containerSize: segSize,
                                        dark: state.isDark,
                                        reduceTransparency: state.reduceTransparency
                                    )
                                } else {
                                    Capsule()
                                        .fill((state.isDark ? Color.white : Color.black).opacity(state.isDark ? 0.16 : 0.10))
                                }
                            }
                            Text(title)
                                .font(.system(size: 11.5, weight: state.selectedSegment == index ? .semibold : .medium))
                                .foregroundStyle(state.selectedSegment == index ? .primary : .secondary)
                        }
                        .frame(width: segW, height: 28)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 3)
        }
    }

    @ViewBuilder
    private func circleButton(symbol: String, tag: Int) -> some View {
        let size = CGSize(width: 34, height: 34)
        let bounds = CGRect(origin: .zero, size: size)
        Button {
            onAction(tag)
        } label: {
            ZStack {
                plateBackground(shape: Circle(), bounds: bounds, size: size)
                Image(systemName: symbol)
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundStyle(.primary)
            }
            .frame(width: 34, height: 34)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func plateBackground<S: Shape>(shape: S, bounds: CGRect, size: CGSize) -> some View {
        switch state.mode {
        case .glass:
            GenieCalibratedGlass.button(
                shape: shape,
                shapeBounds: bounds,
                containerSize: size,
                dark: state.isDark,
                reduceTransparency: state.reduceTransparency
            )
        case .nativeGlass:
            Color.clear
        case .normal:
            shape
                .fill((state.isDark ? Color.white : Color.black).opacity(state.isDark ? 0.10 : 0.06))
                .overlay(shape.stroke((state.isDark ? Color.white : Color.black).opacity(0.12), lineWidth: 0.5))
        }
    }
}

private struct CalibratedFolderPlateView: View {
    let dark: Bool
    let mode: DemoMode
    let reduceTransparency: Bool
    let title: String
    let miniIcons: [NSImage]

    var body: some View {
        let boxSize = CGSize(width: 78, height: 78)
        let boxRect = CGRect(origin: .zero, size: boxSize)
        VStack(spacing: 6) {
            ZStack {
                switch mode {
                case .glass:
                    GenieCalibratedGlass.folder(
                        shape: RoundedRectangle(cornerRadius: 20, style: .continuous),
                        shapeBounds: boxRect,
                        containerSize: boxSize,
                        dark: dark,
                        reduceTransparency: reduceTransparency,
                        includeShadow: true
                    )
                case .nativeGlass:
                    Color.clear
                case .normal:
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill((dark ? Color.white : Color.black).opacity(dark ? 0.11 : 0.07))
                        .overlay(
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .stroke((dark ? Color.white : Color.black).opacity(0.14), lineWidth: 0.5)
                        )
                }
                VStack(spacing: 6) {
                    HStack(spacing: 6) {
                        miniIcon(0)
                        miniIcon(1)
                    }
                    HStack(spacing: 6) {
                        miniIcon(2)
                        miniIcon(3)
                    }
                }
                .padding(12)
            }
            .frame(width: boxSize.width, height: boxSize.height)

            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(dark ? .white : .black)
        }
        .frame(width: 92, height: 102, alignment: .top)
        .environment(\.colorScheme, dark ? .dark : .light)
    }

    @ViewBuilder
    private func miniIcon(_ index: Int) -> some View {
        if index < miniIcons.count {
            Image(nsImage: miniIcons[index])
                .resizable()
                .interpolation(.high)
                .frame(width: 24, height: 24)
        }
    }
}

@MainActor
final class Demo: NSObject, NSApplicationDelegate {
    private let cardRectBottomLeft = CGRect(x: 80, y: 112, width: 640, height: 356)
    private let cardCornerRadius: CGFloat = 24
    private let viewportRect = CGRect(x: 0, y: 0, width: 800, height: 600)

    private var window: DemoWindow!
    private let root = FlippedView()
    private let controlsHost = FlippedView()
    private let shadowPlane = FlippedView()
    private let shadowHost = FlippedView()
    private let shadowLayer = CALayer()
    private let normalBackdrop = NSVisualEffectView()
    private let normalBackdropMask = CAShapeLayer()
    private let glassBackdrop = GenieNativeGlassBackdrop()
    private let nativeInteriorBackdrop = GenieNativeGlassBackdrop()
    private let plane = FlippedView()
    private let card = FlippedView()
    private let headerState = HeaderState()
    private var headerHost: NSHostingView<CalibratedHeaderBar>!
    private var folderHosts: [(title: String, icons: [NSImage], host: NSHostingView<CalibratedFolderPlateView>)] = []
    private var appLabels: [NSTextField] = []

    private let effect = GenieLayerEffect()
    private var expanded = true
    private var mode: DemoMode = GenieNativeGlassBackdrop.isSupported ? .glass : .normal
    private var appearance: DemoAppearance = .dark
    private var timingProfile: GenieTimingProfile = .standard
    private var genieDirection: GenieDirection = .bottom
    private var reduceTransparency = false
    private var phaseStatus = "Expanded"

    private let phaseLabel = NSTextField(labelWithString: "")
    private var modeControl: NSSegmentedControl?
    private var appearanceControl: NSSegmentedControl?
    private var timingControl: NSSegmentedControl?
    private var directionControl: NSSegmentedControl?
    private var activeGlassButton: NSButton?
    private var reduceTransparencyButton: NSButton?
    private let toggleButton = NSButton(title: "Toggle Genie", target: nil, action: nil)

    private var recordDirectory: URL?
    private var autoSelectWindow = false
    private var showInteractiveControls = true

    func applicationDidFinishLaunching(_ notification: Notification) {
        parseArguments()

        _ = GenieGlassAppearance.installActiveAppearance(on: DemoWindow.self) { $0.prefersActiveGlass }

        let isRecording = recordDirectory != nil
        window = DemoWindow(
            contentRect: NSRect(x: 200, y: 180, width: 800, height: 600),
            styleMask: isRecording ? [.borderless] : [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "Genie-CoreAnimation"
        window.isReleasedWhenClosed = false
        window.prefersActiveGlass = true

        root.frame = NSRect(x: 0, y: 0, width: 800, height: 600)
        root.wantsLayer = true
        window.contentView = root

        let wallpaper = NSImageView(frame: root.bounds)
        wallpaper.image = NSImage(contentsOf: Bundle.module.url(forResource: "glacier-blue", withExtension: "png")!)
        wallpaper.imageScaling = .scaleAxesIndependently
        root.addSubview(wallpaper)

        let title = NSTextField(labelWithString: "Genie-CoreAnimation")
        title.font = .systemFont(ofSize: 22, weight: .semibold)
        title.textColor = NSColor(srgbRed: 0.04, green: 0.12, blue: 0.17, alpha: 1)
        title.frame = NSRect(x: 80, y: 34, width: 280, height: 32)
        root.addSubview(title)

        phaseLabel.font = .systemFont(ofSize: 12.5, weight: .medium)
        phaseLabel.textColor = NSColor(srgbRed: 0.04, green: 0.12, blue: 0.17, alpha: 0.82)
        phaseLabel.frame = NSRect(x: 80, y: 68, width: 280, height: 22)
        root.addSubview(phaseLabel)

        if showInteractiveControls {
            setUpInteractiveControls()
        }

        // Exterior shadow plane below the optical backdrop. Keep its warped layer
        // flipped identically to `plane` so mesh Y coordinates match cleanly.
        shadowPlane.frame = root.bounds
        shadowPlane.wantsLayer = true
        shadowPlane.clipsToBounds = false
        shadowHost.frame = root.bounds
        shadowHost.wantsLayer = true
        shadowHost.clipsToBounds = false
        shadowPlane.addSubview(shadowHost)

        let cardFlippedY = viewportRect.height - cardRectBottomLeft.maxY
        let cardFlipped = CGRect(
            x: cardRectBottomLeft.minX,
            y: cardFlippedY,
            width: cardRectBottomLeft.width,
            height: cardRectBottomLeft.height
        )
        let cardLocalOutline = CGPath(
            roundedRect: CGRect(origin: .zero, size: cardRectBottomLeft.size),
            cornerWidth: cardCornerRadius,
            cornerHeight: cardCornerRadius,
            transform: nil
        )
        shadowLayer.frame = root.bounds
        shadowLayer.shadowColor = NSColor.black.cgColor
        shadowLayer.shadowOpacity = 0.24
        shadowLayer.shadowRadius = 20
        shadowLayer.shadowOffset = CGSize(width: 0, height: 8)
        var shadowOffsetTransform = CGAffineTransform(translationX: cardFlipped.minX, y: cardFlipped.minY)
        shadowLayer.shadowPath = cardLocalOutline.copy(using: &shadowOffsetTransform)
        shadowHost.layer?.addSublayer(shadowLayer)
        root.addSubview(shadowPlane)

        // Normal mode backdrop: NSVisualEffectView + CAShapeLayer mask.
        normalBackdrop.frame = root.bounds
        normalBackdrop.blendingMode = .withinWindow
        normalBackdrop.material = .hudWindow
        normalBackdrop.state = .active
        normalBackdrop.wantsLayer = true
        normalBackdropMask.frame = root.bounds
        normalBackdropMask.fillColor = NSColor.black.cgColor
        normalBackdropMask.path = CGPath(
            roundedRect: cardRectBottomLeft,
            cornerWidth: cardCornerRadius,
            cornerHeight: cardCornerRadius,
            transform: nil
        )
        normalBackdrop.layer?.mask = normalBackdropMask
        root.addSubview(normalBackdrop)

        // Liquid Glass mode backdrops: outer native plate, plus interior native
        // plates when running the all-native comparison baseline.
        glassBackdrop.frame = root.bounds
        root.addSubview(glassBackdrop)
        nativeInteriorBackdrop.frame = root.bounds
        root.addSubview(nativeInteriorBackdrop)

        // Foreground mesh plane.
        plane.frame = root.bounds
        plane.wantsLayer = true
        plane.clipsToBounds = false
        root.addSubview(plane)

        card.frame = cardFlipped
        card.wantsLayer = true
        card.layer?.backgroundColor = nil
        card.layer?.cornerRadius = cardCornerRadius
        plane.addSubview(card)

        buildCardContents()

        toggleButton.target = self
        toggleButton.action = #selector(toggle)
        toggleButton.frame = NSRect(x: 325, y: 536, width: 150, height: 34)
        root.addSubview(toggleButton)

        effect.failureHandler = { [weak self] in self?.restoreFallback() }

        applyModeAndAppearance(resetBackdropOutline: true)
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        if let recordDirectory {
            startRecording(to: recordDirectory)
        }
    }

    private func parseArguments() {
        let args = CommandLine.arguments
        if let idx = args.firstIndex(of: "--mode"), args.count > idx + 1,
           let requested = DemoMode(rawValue: args[idx + 1].lowercased()) {
            if requested.usesGlass, !GenieNativeGlassBackdrop.isSupported {
                mode = .normal
            } else {
                mode = requested
            }
        }
        if let idx = args.firstIndex(of: "--appearance"), args.count > idx + 1,
           let requested = DemoAppearance(rawValue: args[idx + 1].lowercased()) {
            appearance = requested
        }
        if let idx = args.firstIndex(of: "--record"), args.count > idx + 1 {
            recordDirectory = URL(fileURLWithPath: args[idx + 1], isDirectory: true)
        }
        autoSelectWindow = args.contains("--auto-window")
        showInteractiveControls = (recordDirectory == nil) || args.contains("--show-controls")
    }

    private func setUpInteractiveControls() {
        // Keep header controls legible on the bright glacier sky even when the card uses Dark Aqua.
        controlsHost.frame = NSRect(x: 368, y: 26, width: 356, height: 86)
        controlsHost.appearance = NSAppearance(named: .aqua)
        root.addSubview(controlsHost)

        let modeSeg = NSSegmentedControl(
            labels: ["Normal", "Hybrid Glass", "Native Glass"],
            trackingMode: .selectOne,
            target: self,
            action: #selector(changeMode(_:))
        )
        modeSeg.controlSize = .small
        modeSeg.font = .systemFont(ofSize: 11, weight: .medium)
        modeSeg.selectedSegment = mode == .normal ? 0 : (mode == .glass ? 1 : 2)
        modeSeg.setEnabled(GenieNativeGlassBackdrop.isSupported, forSegment: 1)
        modeSeg.setEnabled(GenieNativeGlassBackdrop.isSupported, forSegment: 2)
        if !GenieNativeGlassBackdrop.isSupported {
            modeSeg.toolTip = "Liquid Glass requires macOS 26+"
        }
        modeSeg.frame = NSRect(x: 0, y: 0, width: 250, height: 24)
        controlsHost.addSubview(modeSeg)
        modeControl = modeSeg

        let appearanceSeg = NSSegmentedControl(
            labels: ["Dark", "Light"],
            trackingMode: .selectOne,
            target: self,
            action: #selector(changeAppearance(_:))
        )
        appearanceSeg.controlSize = .small
        appearanceSeg.font = .systemFont(ofSize: 11, weight: .medium)
        appearanceSeg.selectedSegment = appearance == .dark ? 0 : 1
        appearanceSeg.frame = NSRect(x: 256, y: 0, width: 96, height: 24)
        controlsHost.addSubview(appearanceSeg)
        appearanceControl = appearanceSeg

        let timingSeg = NSSegmentedControl(
            labels: ["0.5s", "0.4s Fast"],
            trackingMode: .selectOne,
            target: self,
            action: #selector(changeTiming(_:))
        )
        timingSeg.controlSize = .small
        timingSeg.font = .systemFont(ofSize: 11, weight: .medium)
        timingSeg.selectedSegment = timingProfile == .standard ? 0 : 1
        timingSeg.frame = NSRect(x: 0, y: 31, width: 132, height: 24)
        controlsHost.addSubview(timingSeg)
        timingControl = timingSeg

        let dirSeg = NSSegmentedControl(
            labels: ["Bottom", "Top", "Left", "Right"],
            trackingMode: .selectOne,
            target: self,
            action: #selector(changeDirection(_:))
        )
        dirSeg.controlSize = .small
        dirSeg.font = .systemFont(ofSize: 11, weight: .medium)
        dirSeg.selectedSegment = 0
        dirSeg.frame = NSRect(x: 138, y: 31, width: 214, height: 24)
        controlsHost.addSubview(dirSeg)
        directionControl = dirSeg

        let activeBtn = NSButton(
            checkboxWithTitle: "Active Unfocused",
            target: self,
            action: #selector(toggleActiveGlass(_:))
        )
        activeBtn.controlSize = .small
        activeBtn.font = .systemFont(ofSize: 11, weight: .medium)
        activeBtn.state = window.prefersActiveGlass ? .on : .off
        activeBtn.frame = NSRect(x: 0, y: 63, width: 146, height: 18)
        controlsHost.addSubview(activeBtn)
        activeGlassButton = activeBtn

        let reduceBtn = NSButton(
            checkboxWithTitle: "Reduce Transparency",
            target: self,
            action: #selector(toggleReduceTransparency(_:))
        )
        reduceBtn.controlSize = .small
        reduceBtn.font = .systemFont(ofSize: 11, weight: .medium)
        reduceBtn.state = reduceTransparency ? .on : .off
        reduceBtn.frame = NSRect(x: 152, y: 63, width: 196, height: 18)
        controlsHost.addSubview(reduceBtn)
        reduceTransparencyButton = reduceBtn
    }

    private func buildCardContents() {
        headerHost = NSHostingView(
            rootView: CalibratedHeaderBar(state: headerState) { [weak self] _ in
                guard let self, let layer = self.headerHost.layer else { return }
                GenieGlassInteraction.setPressScale(0.985, on: layer, animated: true)
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
                    GenieGlassInteraction.setPressScale(1, on: layer, animated: true)
                }
            }
        )
        headerHost.sizingOptions = []
        headerHost.frame = NSRect(x: 0, y: 20, width: 640, height: 34)
        headerHost.wantsLayer = true
        card.addSubview(headerHost)

        let apps: [(String, String)] = [
            ("Finder", "/System/Library/CoreServices/Finder.app"),
            ("Safari", "/System/Cryptexes/App/System/Applications/Safari.app"),
            ("Mail", "/System/Applications/Mail.app"),
            ("Photos", "/System/Applications/Photos.app"),
            ("Notes", "/System/Applications/Notes.app"),
            ("Calendar", "/System/Applications/Calendar.app"),
            ("Reminders", "/System/Applications/Reminders.app"),
            ("Music", "/System/Applications/Music.app"),
            ("Messages", "/System/Applications/Messages.app"),
            ("Maps", "/System/Applications/Maps.app"),
            ("Weather", "/System/Applications/Weather.app"),
            ("Settings", "/System/Applications/System Settings.app"),
        ]
        let icons = apps.map { ($0.0, NSWorkspace.shared.icon(forFile: $0.1)) }

        let folderSpecs: [(col: Int, title: String, slice: ArraySlice<(String, NSImage)>)] = [
            (0, "Productivity", icons[4..<8]),
            (5, "Explore", icons[8..<12]),
        ]
        for spec in folderSpecs {
            let x = 22 + CGFloat(spec.col) * 100 - 4
            let y: CGFloat = 76
            let miniImages = spec.slice.map(\.1)
            let host = NSHostingView(
                rootView: CalibratedFolderPlateView(
                    dark: appearance == .dark,
                    mode: mode,
                    reduceTransparency: reduceTransparency,
                    title: spec.title,
                    miniIcons: miniImages
                )
            )
            host.sizingOptions = []
            host.frame = NSRect(x: x, y: y, width: 92, height: 102)
            host.wantsLayer = true
            card.addSubview(host)
            folderHosts.append((spec.title, miniImages, host))
        }

        // Remaining visible grid slots (row 0 cols 1..4, row 1 cols 0..5).
        let gridIcons: [(slot: Int, name: String, image: NSImage)] = [
            (1, icons[0].0, icons[0].1),
            (2, icons[1].0, icons[1].1),
            (3, icons[2].0, icons[2].1),
            (4, icons[3].0, icons[3].1),
            (6, icons[4].0, icons[4].1),
            (7, icons[5].0, icons[5].1),
            (8, icons[7].0, icons[7].1),
            (9, icons[8].0, icons[8].1),
            (10, icons[9].0, icons[9].1),
            (11, icons[11].0, icons[11].1),
        ]

        for entry in gridIcons {
            let x = 22 + CGFloat(entry.slot % 6) * 100
            let y: CGFloat = entry.slot < 6 ? 80 : 212
            let icon = NSImageView(frame: NSRect(x: x + 10, y: y, width: 64, height: 64))
            icon.image = entry.image
            icon.imageScaling = .scaleProportionallyUpOrDown
            icon.setAccessibilityLabel(entry.name)
            card.addSubview(icon)

            let label = NSTextField(labelWithString: entry.name)
            label.alignment = .center
            label.font = .systemFont(ofSize: 11, weight: .medium)
            label.textColor = .labelColor
            label.frame = NSRect(x: x, y: y + 72, width: 84, height: 20)
            card.addSubview(label)
            appLabels.append(label)
        }
    }

    private var effectiveMode: DemoMode {
        mode.usesGlass && !GenieNativeGlassBackdrop.isSupported ? .normal : mode
    }

    private func interiorCardLocalOutlines() -> [CGPath] {
        [
            CGPath(roundedRect: CGRect(x: 22, y: 20, width: 224, height: 34), cornerWidth: 17, cornerHeight: 17, transform: nil),
            CGPath(roundedRect: CGRect(x: 280, y: 20, width: 228, height: 34), cornerWidth: 17, cornerHeight: 17, transform: nil),
            CGPath(roundedRect: CGRect(x: 542, y: 20, width: 34, height: 34), cornerWidth: 17, cornerHeight: 17, transform: nil),
            CGPath(roundedRect: CGRect(x: 584, y: 20, width: 34, height: 34), cornerWidth: 17, cornerHeight: 17, transform: nil),
            CGPath(roundedRect: CGRect(x: 25, y: 76, width: 78, height: 78), cornerWidth: 20, cornerHeight: 20, transform: nil),
            CGPath(roundedRect: CGRect(x: 525, y: 76, width: 78, height: 78), cornerWidth: 20, cornerHeight: 20, transform: nil),
        ]
    }

    private func applyModeAndAppearance(resetBackdropOutline: Bool) {
        let activeMode = effectiveMode
        let isGlass = activeMode.usesGlass
        let isNativeGlass = activeMode == .nativeGlass
        let isDark = appearance == .dark
        root.appearance = appearance.nsAppearance
        normalBackdrop.appearance = appearance.nsAppearance
        glassBackdrop.appearance = appearance.nsAppearance
        nativeInteriorBackdrop.appearance = appearance.nsAppearance
        card.appearance = appearance.nsAppearance

        headerState.mode = activeMode
        headerState.isDark = isDark
        headerState.reduceTransparency = reduceTransparency
        for entry in folderHosts {
            entry.host.rootView = CalibratedFolderPlateView(
                dark: isDark,
                mode: activeMode,
                reduceTransparency: reduceTransparency,
                title: entry.title,
                miniIcons: entry.icons
            )
        }
        for label in appLabels {
            label.textColor = .labelColor
        }

        normalBackdrop.isHidden = isGlass || !expanded
        glassBackdrop.isHidden = !isGlass || !expanded
        nativeInteriorBackdrop.isHidden = !isNativeGlass || !expanded
        shadowPlane.isHidden = !isGlass || !expanded

        if resetBackdropOutline {
            if isGlass {
                let cardFlipped = CGRect(
                    x: cardRectBottomLeft.minX,
                    y: viewportRect.height - cardRectBottomLeft.maxY,
                    width: cardRectBottomLeft.width,
                    height: cardRectBottomLeft.height
                )
                let restingPath = CGPath(
                    roundedRect: cardFlipped,
                    cornerWidth: cardCornerRadius,
                    cornerHeight: cardCornerRadius,
                    transform: nil
                )
                glassBackdrop.update(outline: restingPath, visible: expanded)
                if isNativeGlass {
                    var offset = CGAffineTransform(translationX: cardFlipped.minX, y: cardFlipped.minY)
                    let interiorPaths = interiorCardLocalOutlines().compactMap { $0.copy(using: &offset) }
                    nativeInteriorBackdrop.update(outlines: interiorPaths, visible: expanded)
                } else {
                    nativeInteriorBackdrop.update(outlines: [], visible: false)
                }
                shadowLayer.shadowOpacity = isDark ? 0.30 : 0.16
            } else {
                normalBackdropMask.path = CGPath(
                    roundedRect: cardRectBottomLeft,
                    cornerWidth: cardCornerRadius,
                    cornerHeight: cardCornerRadius,
                    transform: nil
                )
                nativeInteriorBackdrop.update(outlines: [], visible: false)
            }
        }
        updatePhaseLabel()
    }

    private func updatePhaseLabel() {
        phaseLabel.stringValue = "\(effectiveMode.displayName) · \(appearance.displayName) · \(phaseStatus)"
    }

    @objc private func changeMode(_ sender: NSSegmentedControl) {
        switch sender.selectedSegment {
        case 0: mode = .normal
        case 1: mode = .glass
        default: mode = .nativeGlass
        }
        applyModeAndAppearance(resetBackdropOutline: !effect.isAnimating)
    }

    @objc private func changeAppearance(_ sender: NSSegmentedControl) {
        appearance = sender.selectedSegment == 0 ? .dark : .light
        applyModeAndAppearance(resetBackdropOutline: !effect.isAnimating)
    }

    @objc private func changeTiming(_ sender: NSSegmentedControl) {
        timingProfile = sender.selectedSegment == 0 ? .standard : .gentleFast
    }

    @objc private func changeDirection(_ sender: NSSegmentedControl) {
        switch sender.selectedSegment {
        case 0: genieDirection = .bottom
        case 1: genieDirection = .top
        case 2: genieDirection = .left
        default: genieDirection = .right
        }
    }

    @objc private func toggleActiveGlass(_ sender: NSButton) {
        window.prefersActiveGlass = sender.state == .on
        glassBackdrop.needsDisplay = true
        nativeInteriorBackdrop.needsDisplay = true
    }

    @objc private func toggleReduceTransparency(_ sender: NSButton) {
        reduceTransparency = sender.state == .on
        applyModeAndAppearance(resetBackdropOutline: !effect.isAnimating)
    }

    private func mouthRect(for direction: GenieDirection) -> CGRect {
        switch direction {
        case .bottom, .auto:
            return CGRect(x: 360, y: 68, width: 80, height: 0.5)
        case .top:
            return CGRect(x: 360, y: 492, width: 80, height: 0.5)
        case .left:
            return CGRect(x: 18, y: 250, width: 0.5, height: 80)
        case .right:
            return CGRect(x: 782, y: 250, width: 0.5, height: 80)
        }
    }

    @objc private func toggle() {
        let opening = !expanded
        expanded = opening
        if effect.isAnimating, effect.reverse(opening: opening, completion: { [weak self] in self?.settled(opening) }) {
            phaseStatus = opening ? "Reversing → Opening" : "Reversing → Closing"
            updatePhaseLabel()
            return
        }
        phaseStatus = opening ? "Opening" : "Closing"
        updatePhaseLabel()

        plane.isHidden = false
        let activeMode = effectiveMode
        let useGlass = activeMode.usesGlass
        let useNativeInterior = activeMode == .nativeGlass
        normalBackdrop.isHidden = useGlass
        glassBackdrop.isHidden = !useGlass
        nativeInteriorBackdrop.isHidden = !useNativeInterior
        shadowPlane.isHidden = !useGlass

        plane.layer?.contentsFormat = .RGBA8Uint
        if #available(macOS 26.0, *) {
            plane.layer?.preferredDynamicRange = .standard
        }
        plane.layer?.shouldRasterize = true
        plane.layer?.rasterizationScale = window.backingScaleFactor

        let cardOutline = CGPath(
            roundedRect: CGRect(origin: .zero, size: cardRectBottomLeft.size),
            cornerWidth: cardCornerRadius,
            cornerHeight: cardCornerRadius,
            transform: nil
        )
        let interiorOutlines = useNativeInterior ? interiorCardLocalOutlines() : []

        let transitionDuration: TimeInterval = timingProfile == .gentleFast ? 0.4 : 0.5
        let targetMouth = mouthRect(for: genieDirection)
        let started: Bool
        if useGlass {
            started = effect.play(
                layer: plane.layer!,
                source: cardRectBottomLeft,
                viewport: viewportRect,
                target: targetMouth,
                direction: genieDirection,
                opening: opening,
                duration: transitionDuration,
                timing: timingProfile,
                backingScale: window.backingScaleFactor,
                screen: window.screen,
                liveShadowLayer: shadowPlane.layer,
                liveMaterial: { [weak self] map, visible in
                    self?.glassBackdrop.update(outline: map(cardOutline), visible: visible)
                    if useNativeInterior {
                        self?.nativeInteriorBackdrop.update(
                            outlines: interiorOutlines.map { map($0) },
                            visible: visible
                        )
                    }
                }
            ) { [weak self] in
                self?.settled(opening)
            }
        } else {
            started = effect.play(
                layer: plane.layer!,
                source: cardRectBottomLeft,
                viewport: viewportRect,
                target: targetMouth,
                direction: genieDirection,
                opening: opening,
                duration: transitionDuration,
                timing: timingProfile,
                backingScale: window.backingScaleFactor,
                backdropMask: normalBackdropMask,
                materialInset: 0,
                materialRadius: cardCornerRadius,
                screen: window.screen
            ) { [weak self] in
                self?.settled(opening)
            }
        }
        if !started {
            restoreFallback()
        }
    }

    private func settled(_ opening: Bool) {
        phaseStatus = opening ? "Expanded" : "Collapsed"
        updatePhaseLabel()
        plane.isHidden = !opening
        plane.layer?.shouldRasterize = false
        let activeMode = effectiveMode
        let useGlass = activeMode.usesGlass
        normalBackdrop.isHidden = useGlass || !opening
        glassBackdrop.isHidden = !useGlass || !opening
        nativeInteriorBackdrop.isHidden = activeMode != .nativeGlass || !opening
        shadowPlane.isHidden = !useGlass || !opening
    }

    private func restoreFallback() {
        effect.cancel()
        expanded = true
        plane.isHidden = false
        plane.layer?.shouldRasterize = false
        phaseStatus = "Unavailable — restored"
        applyModeAndAppearance(resetBackdropOutline: true)
        window.title = "Private mesh unavailable — content restored safely"
    }

    private func startRecording(to output: URL) {
        Task { @MainActor in
            do {
                guard #available(macOS 15.2, *) else { throw NativeRecordingError.unavailable }
                try FileManager.default.createDirectory(at: output, withIntermediateDirectories: true)
                try await Task.sleep(for: .seconds(1.5))
                let materialDesc: String
                switch effectiveMode {
                case .glass:
                    materialDesc = "Hybrid Liquid Glass (native .glassEffect outer plate + _hasActiveAppearance + calibrated SDR interior glass)"
                case .nativeGlass:
                    materialDesc = "Pure Native Liquid Glass (7 live .glassEffect plates + _hasActiveAppearance synced via liveMaterial)"
                case .normal:
                    materialDesc = "NSVisualEffectView (within-window live blur)"
                }
                let recorder = try NativeVideoCapture(
                    url: output.appendingPathComponent("genie-native.mp4"),
                    width: 1600,
                    height: 1200,
                    materialDescription: materialDesc
                )
                try await recorder.start(window: self.window, autoSelectWindow: autoSelectWindow)
                try await Task.sleep(for: .seconds(0.8))
                self.toggle()
                try await Task.sleep(for: .seconds(1.0))
                self.toggle()
                try await Task.sleep(for: .seconds(1.1))
                // Mid-motion close -> open reversal
                self.toggle()
                try await Task.sleep(for: .seconds(0.24))
                self.toggle()
                try await Task.sleep(for: .seconds(1.1))

                if effectiveMode.usesGlass {
                    // Showcase Light appearance with open/close pass
                    appearance = .light
                    applyModeAndAppearance(resetBackdropOutline: true)
                    try await Task.sleep(for: .seconds(0.8))
                    self.toggle()
                    try await Task.sleep(for: .seconds(1.0))
                    self.toggle()
                    try await Task.sleep(for: .seconds(1.2))
                    // Showcase interactive segment pill cleanly in the settled Light state.
                    self.headerState.selectedSegment = 1
                    try await Task.sleep(for: .seconds(0.45))
                    self.headerState.selectedSegment = 0
                    try await Task.sleep(for: .seconds(0.45))
                }

                try await Task.sleep(for: .seconds(0.5))
                try await recorder.finish(metadata: output.appendingPathComponent("capture.json"))
            } catch {
                print("Native recording failed: \(error)")
            }
            NSApp.terminate(nil)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
    func applicationWillTerminate(_ notification: Notification) { effect.cancel() }
}

enum NativeRecordingError: Error { case unavailable }

MainActor.assumeIsolated {
    let app = NSApplication.shared
    app.setActivationPolicy(.regular)
    let demo = Demo()
    app.delegate = demo
    withExtendedLifetime(demo) { app.run() }
}
