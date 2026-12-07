import AppKit
import SwiftUI

#if os(macOS) && compiler(>=6.2)
@available(macOS 26.0, *)
private final class GenieGlassOutlineState: ObservableObject {
    @Published var path = Path()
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
        Color.clear.glassEffect(.regular, in: GenieGlassOutlineShape(outline: state.path))
    }
}
#endif

/// Flipped AppKit host that renders a single live macOS 26+ `.glassEffect(.regular)`
/// outline synced with `GenieLayerEffect`'s `liveMaterial` callback.
@MainActor public final class GenieNativeGlassBackdrop: NSView {
    public static var isSupported: Bool {
        #if os(macOS) && compiler(>=6.2)
        if #available(macOS 26.0, *) { return true }
        #endif
        return false
    }

    private var applyOutline: ((CGPath, Bool) -> Void)?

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
            applyOutline = { [weak self, weak hosting] path, visible in
                guard let self, let hosting else { return }
                self.isHidden = !visible
                guard visible else { return }
                if hosting.frame != self.bounds {
                    hosting.frame = self.bounds
                }
                let localPath: Path
                if self.frame.origin != .zero {
                    var offset = CGAffineTransform(translationX: -self.frame.minX, y: -self.frame.minY)
                    localPath = Path(path.copy(using: &offset) ?? path)
                } else {
                    localPath = Path(path)
                }
                var transaction = Transaction()
                transaction.disablesAnimations = true
                withTransaction(transaction) {
                    state.path = localPath
                }
                hosting.layoutSubtreeIfNeeded()
            }
        }
        #endif
    }

    /// Updates the native glass outline in viewport coordinates.
    public func update(outline path: CGPath, visible: Bool) {
        applyOutline?(path, visible)
    }

    public override func layout() {
        super.layout()
        for subview in subviews where subview.frame != bounds {
            subview.frame = bounds
        }
    }
}
