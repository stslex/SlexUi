import AppKit
import SwiftUI
import Testing
@testable import SlexUi

private struct SelectionProbe: View {
    let slot: CGFloat
    let sample: (CGFloat) -> Void
    var body: some View {
        SelectionTravel(position: slot) { pose in
            Rectangle().frame(width: 20, height: 20)
                .offset(x: 20 * pose.slot)
                .onChange(of: pose.slot, initial: true) { _, value in sample(value) }
        }
    }
}

// Exercise the paused TimelineView in a real window when an interactive
// desktop is available. The pure interpolation tests also run on CI.
@MainActor @Test(.enabled(if: ProcessInfo.processInfo.environment["SLEX_UI_WINDOW_TESTS"] == "1"))
func selectionRestartsAfterIdle() async throws {
    _ = NSApplication.shared
    guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
    var samples = [CGFloat]()
    func probe(_ slot: CGFloat) -> SelectionProbe {
        SelectionProbe(slot: slot) { samples.append($0) }
    }
    let host = NSHostingView(rootView: probe(0))
    let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 240, height: 80),
                          styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    window.contentView = host
    defer { window.close() }
    window.alphaValue = 0.02
    window.orderFront(nil)
    try await Task.sleep(for: .seconds(5))
    host.rootView = probe(4)
    try await Task.sleep(for: .milliseconds(650))
    #expect(samples.first == 0)
    #expect(samples.contains { $0 > 0 && $0 < 4 })
    #expect(samples.last == 4)
    samples.removeAll()
    host.rootView = probe(0)
    try await Task.sleep(for: .milliseconds(120))
    host.rootView = probe(3)
    try await Task.sleep(for: .milliseconds(650))
    #expect(samples.contains { $0 > 0 && $0 < 4 })
    #expect(samples.last == 3)
}
