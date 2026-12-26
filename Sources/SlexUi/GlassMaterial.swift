import AppKit
import SwiftUI

extension View {
    /// Apply once at the window root, behind any local tints. Opaque page
    /// backgrounds will hide the desktop blur. The window's own background
    /// is restored when the modifier goes away or transparency is reduced.
    public func slexWindowGlass() -> some View {
        background { WindowGlass().ignoresSafeArea() }
    }
}

private struct WindowGlass: View {
    @Environment(\.accessibilityReduceTransparency) private var opaque

    var body: some View {
        if opaque {
            Color(nsColor: .windowBackgroundColor)
        } else {
            GlassMaterial(mode: .behindWindow)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
        }
    }
}

/// Keep only the material active. Buttons, keyboard focus and the window's
/// normal active/inactive signaling must still follow the application.
struct GlassMaterial: NSViewRepresentable {
    let mode: NSVisualEffectView.BlendingMode

    func makeNSView(context: Context) -> Backdrop {
        let view = Backdrop()
        view.identifier = NSUserInterfaceItemIdentifier(
            mode == .behindWindow ? "SlexUi.windowMaterial" : "SlexUi.controlMaterial"
        )
        view.blendingMode = mode
        view.material = mode == .behindWindow ? .sidebar : .popover
        view.state = .active
        view.wantsLayer = true
        view.setAccessibilityElement(false)
        return view
    }

    func updateNSView(_ view: Backdrop, context: Context) {}

    final class Backdrop: NSVisualEffectView {
        private var previous: (opaque: Bool, color: NSColor, title: Bool)?

        override func hitTest(_ point: NSPoint) -> NSView? { nil }

        override func viewWillMove(toWindow newWindow: NSWindow?) {
            if let window, window !== newWindow, let previous {
                window.backgroundColor = previous.color
                window.isOpaque = previous.opaque
                window.titlebarAppearsTransparent = previous.title
                self.previous = nil
            }
            super.viewWillMove(toWindow: newWindow)
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            guard blendingMode == .behindWindow, let window, previous == nil else { return }
            previous = (window.isOpaque, window.backgroundColor, window.titlebarAppearsTransparent)
            window.isOpaque = false
            window.backgroundColor = .clear
            window.titlebarAppearsTransparent = true
        }
    }
}
