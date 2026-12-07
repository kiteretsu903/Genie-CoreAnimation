import AppKit
import SwiftUI

#if os(macOS) && compiler(>=6.2)
@available(macOS 26.0, *)
private final class GenieGlassOutlineState: ObservableObject {
    @Published var paths: [Path] = []
}

@available(macOS 26.0, *)
private struct GenieGlassOutlineShape: Shape {
    let outline: Path
    func path(in rect: CGRect) -> Path { outline }
}

@available(macOS 26.0, *)
private struct GenieNativeGlassMaterialView: View {
    @ObservedObject var state: GenieGlassOutlineState
    var body: some View {
        ZStack {
            ForEach(Array(state.paths.enumerated()), id: \.offset) { _, outline in
                Color.clear.glassEffect(.regular, in: GenieGlassOutlineShape(outline: outline))
            }
        }
    }
}
#endif

/// Flipped AppKit host that renders one or more live macOS 26+ `.glassEffect(.regular)`
/// outlines synced with `GenieLayerEffect`'s `liveMaterial` callback.
@MainActor public final class GenieNativeGlassBackdrop: NSView {
    public static var isSupported: Bool {
        #if os(macOS) && compiler(>=6.2)
        if #available(macOS 26.0, *) { return true }
        #endif
        return false
    }

    private var applyOutlines: (([CGPath], Bool) -> Void)?

    public override var isFlipped: Bool { true }
    public override func hitTest(_ point: NSPoint) -> NSView? { nil }

    public override init(frame frameRect: NSRect) {
        super.init(frame: frameRect)
        wantsLayer = true
        clipsToBounds = false
        setUpMaterialIfSupported()
    }

    public required init?(coder: NSCoder) {
        super.init(coder: coder)
        wantsLayer = true
        clipsToBounds = false
        setUpMaterialIfSupported()
    }

    private func setUpMaterialIfSupported() {
        #if os(macOS) && compiler(>=6.2)
        if #available(macOS 26.0, *) {
            let state = GenieGlassOutlineState()
            let hosting = NSHostingView(rootView: GenieNativeGlassMaterialView(state: state))
            hosting.sizingOptions = []
            hosting.clipsToBounds = false
            hosting.frame = bounds
            hosting.setAccessibilityElement(false)
            addSubview(hosting)
            applyOutlines = { [weak self, weak hosting] paths, visible in
                guard let self, let hosting else { return }
                self.isHidden = !visible
                guard visible else { return }
                if hosting.frame != self.bounds {
                    hosting.frame = self.bounds
                }
                let origin = self.frame.origin
                let localPaths: [Path]
                if origin != .zero {
                    var offset = CGAffineTransform(translationX: -origin.x, y: -origin.y)
                    localPaths = paths.map { Path($0.copy(using: &offset) ?? $0) }
                } else {
                    localPaths = paths.map { Path($0) }
                }
                var transaction = Transaction()
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    state.paths = localPaths
                }
                hosting.layoutSubtreeIfNeeded()
            }
        }
        #endif
    }

    /// Updates a single native glass outline in viewport coordinates.
    public func update(outline path: CGPath, visible: Bool) {
        applyOutlines?([path], visible)
    }

    /// Updates multiple native glass outlines in viewport coordinates.
    public func update(outlines paths: [CGPath], visible: Bool) {
        applyOutlines?(paths, visible)
    }

    public override func layout() {
        super.layout()
        for subview in subviews where subview.frame != bounds {
            subview.frame = bounds
        }
    }
}
