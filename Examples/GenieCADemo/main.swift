import AppKit
import GenieLiquidGlass
import GenieWarpMesh
import SwiftUI

enum DemoMode: String {
    case normal
    case glass

    var displayName: String {
        switch self {
        case .normal: return "Normal"
        case .glass: return "Liquid Glass"
        }
    }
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
    @Published var isGlass = true
    @Published var isDark = true
    @Published var selectedSegment = 0
}

private struct CalibratedHeaderBar: View {
    @ObservedObject var state: HeaderState
    var onAction: (Int) -> Void

    private let segments = ["Apps", "Categories", "List"]

    var body: some View {
        HStack(spacing: 10) {
            searchPill
                .frame(width: 224, height: 34)
            Spacer(minLength: 8)
            modePicker
                .frame(width: 228, height: 34)
            Spacer(minLength: 8)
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
                                if state.isGlass {
                                    GenieCalibratedGlass.selection(
                                        shape: Capsule(),
                                        shapeBounds: CGRect(origin: .zero, size: segSize),
                                        containerSize: segSize,
                                        dark: state.isDark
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
        if state.isGlass {
            GenieCalibratedGlass.button(
                shape: shape,
                shapeBounds: bounds,
                containerSize: size,
                dark: state.isDark
            )
        } else {
            shape
                .fill((state.isDark ? Color.white : Color.black).opacity(state.isDark ? 0.10 : 0.06))
                .overlay(shape.stroke((state.isDark ? Color.white : Color.black).opacity(0.12), lineWidth: 0.5))
        }
    }
}

private struct CalibratedFolderPlateView: View {
    let dark: Bool
    let isGlass: Bool
    let title: String
    let miniIcons: [NSImage]

    var body: some View {
        let boxSize = CGSize(width: 78, height: 78)
        let boxRect = CGRect(origin: .zero, size: boxSize)
        VStack(spacing: 6) {
            ZStack {
                if isGlass {
                    GenieCalibratedGlass.folder(
                        shape: RoundedRectangle(cornerRadius: 20, style: .continuous),
                        shapeBounds: boxRect,
                        containerSize: boxSize,
                        dark: dark,
                        includeShadow: true
                    )
                } else {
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
        .frame(width: 92, height: 102)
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
    private let mouthRect = CGRect(x: 360, y: 68, width: 80, height: 0.5)

    private var window: DemoWindow!
    private let root = FlippedView()
    private let shadowPlane = FlippedView()
    private let shadowHost = FlippedView()
    private let shadowLayer = CALayer()
    private let normalBackdrop = NSVisualEffectView()
    private let normalBackdropMask = CAShapeLayer()
    private let glassBackdrop = GenieNativeGlassBackdrop()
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
    private var phaseStatus = "Expanded"

    private let phaseLabel = NSTextField(labelWithString: "")
    private var modeControl: NSSegmentedControl?
    private var appearanceControl: NSSegmentedControl?
    private var activeGlassButton: NSButton?
    private let toggleButton = NSButton(title: "Toggle Genie", target: nil, action: nil)

    private var recordDirectory: URL?
    private var autoSelectWindow = false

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
        title.frame = NSRect(x: 80, y: 38, width: 340, height: 32)
        root.addSubview(title)

        phaseLabel.font = .systemFont(ofSize: 13, weight: .medium)
        phaseLabel.textColor = NSColor(srgbRed: 0.04, green: 0.12, blue: 0.17, alpha: 0.82)
        phaseLabel.frame = NSRect(x: 80, y: 74, width: 360, height: 22)
        root.addSubview(phaseLabel)

        if !isRecording {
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

        // Liquid Glass mode backdrop: live .glassEffect(.regular) outline host.
        glassBackdrop.frame = root.bounds
        root.addSubview(glassBackdrop)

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
            if requested == .glass, !GenieNativeGlassBackdrop.isSupported {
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
    }

    private func setUpInteractiveControls() {
        let modeSeg = NSSegmentedControl(
            labels: ["Normal", "Liquid Glass"],
            trackingMode: .selectOne,
            target: self,
            action: #selector(changeMode(_:))
        )
        modeSeg.selectedSegment = mode == .normal ? 0 : 1
        modeSeg.setEnabled(GenieNativeGlassBackdrop.isSupported, forSegment: 1)
        if !GenieNativeGlassBackdrop.isSupported {
            modeSeg.toolTip = "Liquid Glass requires macOS 26+"
        }
        modeSeg.frame = NSRect(x: 472, y: 42, width: 152, height: 26)
        root.addSubview(modeSeg)
        modeControl = modeSeg

        let appearanceSeg = NSSegmentedControl(
            labels: ["Dark", "Light"],
            trackingMode: .selectOne,
            target: self,
            action: #selector(changeAppearance(_:))
        )
        appearanceSeg.selectedSegment = appearance == .dark ? 0 : 1
        appearanceSeg.frame = NSRect(x: 632, y: 42, width: 88, height: 26)
        root.addSubview(appearanceSeg)
        appearanceControl = appearanceSeg

        let activeBtn = NSButton(
            checkboxWithTitle: "Keep Glass Active Unfocused",
            target: self,
            action: #selector(toggleActiveGlass(_:))
        )
        activeBtn.state = window.prefersActiveGlass ? .on : .off
        activeBtn.frame = NSRect(x: 472, y: 74, width: 248, height: 20)
        root.addSubview(activeBtn)
        activeGlassButton = activeBtn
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
                    isGlass: mode == .glass,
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

    private func applyModeAndAppearance(resetBackdropOutline: Bool) {
        let isGlass = mode == .glass && GenieNativeGlassBackdrop.isSupported
        let isDark = appearance == .dark
        root.appearance = appearance.nsAppearance
        normalBackdrop.appearance = appearance.nsAppearance
        glassBackdrop.appearance = appearance.nsAppearance
        card.appearance = appearance.nsAppearance

        headerState.isGlass = isGlass
        headerState.isDark = isDark
        for entry in folderHosts {
            entry.host.rootView = CalibratedFolderPlateView(
                dark: isDark,
                isGlass: isGlass,
                title: entry.title,
                miniIcons: entry.icons
            )
        }
        for label in appLabels {
            label.textColor = .labelColor
        }

        normalBackdrop.isHidden = isGlass || !expanded
        glassBackdrop.isHidden = !isGlass || !expanded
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
                shadowLayer.shadowOpacity = isDark ? 0.30 : 0.16
            } else {
                normalBackdropMask.path = CGPath(
                    roundedRect: cardRectBottomLeft,
                    cornerWidth: cardCornerRadius,
                    cornerHeight: cardCornerRadius,
                    transform: nil
                )
            }
        }
        updatePhaseLabel()
    }

    private func updatePhaseLabel() {
        phaseLabel.stringValue = "\(mode.displayName) · \(appearance.displayName) · \(phaseStatus)"
    }

    @objc private func changeMode(_ sender: NSSegmentedControl) {
        mode = sender.selectedSegment == 0 ? .normal : .glass
        applyModeAndAppearance(resetBackdropOutline: !effect.isAnimating)
    }

    @objc private func changeAppearance(_ sender: NSSegmentedControl) {
        appearance = sender.selectedSegment == 0 ? .dark : .light
        applyModeAndAppearance(resetBackdropOutline: !effect.isAnimating)
    }

    @objc private func toggleActiveGlass(_ sender: NSButton) {
        window.prefersActiveGlass = sender.state == .on
        glassBackdrop.needsDisplay = true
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
        let useGlass = mode == .glass && GenieNativeGlassBackdrop.isSupported
        normalBackdrop.isHidden = useGlass
        glassBackdrop.isHidden = !useGlass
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

        let started: Bool
        if useGlass {
            started = effect.play(
                layer: plane.layer!,
                source: cardRectBottomLeft,
                viewport: viewportRect,
                target: mouthRect,
                direction: .bottom,
                opening: opening,
                backingScale: window.backingScaleFactor,
                screen: window.screen,
                liveShadowLayer: shadowPlane.layer,
                liveMaterial: { [weak self] map, visible in
                    self?.glassBackdrop.update(outline: map(cardOutline), visible: visible)
                }
            ) { [weak self] in
                self?.settled(opening)
            }
        } else {
            started = effect.play(
                layer: plane.layer!,
                source: cardRectBottomLeft,
                viewport: viewportRect,
                target: mouthRect,
                direction: .bottom,
                opening: opening,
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
        let useGlass = mode == .glass && GenieNativeGlassBackdrop.isSupported
        normalBackdrop.isHidden = useGlass || !opening
        glassBackdrop.isHidden = !useGlass || !opening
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
                let materialDesc = mode == .glass
                    ? "Hybrid Liquid Glass (native .glassEffect outer plate + _hasActiveAppearance + calibrated SDR interior glass)"
                    : "NSVisualEffectView (within-window live blur)"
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

                if mode == .glass {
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
