import AppKit
import ScreenCaptureKit
import SwiftUI
import Testing
@testable import SlexUi

private final class FocusTestWindow: NSWindow {
    override var canBecomeKey: Bool { true }
}

private struct MaterialRow: View {
    let active: Bool
    var body: some View {
        HStack(spacing: 0) {
            SlexSelection(in: SlexMetrics.rowShape)
                .frame(width: 124, height: 44).frame(width: 144)
            Button("Apply", systemImage: "checkmark") {}
                .buttonStyle(SlexActionStyle(.prominent)).frame(width: 144)
            Button("Delete", systemImage: "trash", role: .destructive) {}
                .buttonStyle(SlexActionStyle(.destructive)).frame(width: 144)
            Button("More", systemImage: "ellipsis") {}
                .buttonStyle(SlexActionStyle(.icon)).frame(width: 144)
        }
        .frame(height: 72)
        .background(Color(nsColor: .windowBackgroundColor))
        .slexTheme()
        .environment(\.appearsActive, active)
    }
}

// Capture only this test process's own window. Bitmap caching the hosting
// view omits the compositor's material, which is the subject of the test.
@MainActor private func sampleSurfaces(_ window: NSWindow) async throws -> [SIMD3<Double>] {
    let surfaces = try await SCShareableContent.currentProcess
    let target = try #require(surfaces.windows.first { $0.windowID == CGWindowID(window.windowNumber) })
    let options = SCStreamConfiguration()
    options.ignoreShadowsSingleWindow = true
    options.showsCursor = false
    options.width = 1152
    options.height = 144
    let image = try await SCScreenshotManager.captureImage(
        contentFilter: SCContentFilter(desktopIndependentWindow: target), configuration: options)
    let bitmap = NSBitmapImageRep(cgImage: image)
    return try (0..<4).map { slot in
        // Stay below the glyphs and inside the rounded rim.
        var color = SIMD3<Double>.zero
        for offset in -6...6 {
            let pixel = try #require(bitmap.colorAt(x: 144 + slot * 288 + offset, y: 94)?.usingColorSpace(.sRGB))
            color += SIMD3(Double(pixel.redComponent), Double(pixel.greenComponent), Double(pixel.blueComponent))
        }
        return color / 13
    }
}

@MainActor @Test(.enabled(if: ProcessInfo.processInfo.environment["SLEX_UI_WINDOW_TESTS"] == "1"))
func glassTintSurvivesWindowFocusChanges() async throws {
    _ = NSApplication.shared
    let screen = try #require(NSScreen.screens.first).frame
    let window = FocusTestWindow(contentRect: NSRect(x: screen.minX - 568, y: screen.minY - 64, width: 576, height: 72),
                                 styleMask: .borderless, backing: .buffered, defer: false)
    let other = FocusTestWindow(contentRect: NSRect(x: screen.minX - 24, y: screen.minY - 24, width: 32, height: 32),
                                styleMask: .borderless, backing: .buffered, defer: false)
    let host = NSHostingView(rootView: MaterialRow(active: true))
    window.contentView = host
    for testWindow in [window, other] {
        testWindow.isReleasedWhenClosed = false
        testWindow.ignoresMouseEvents = true
        testWindow.hasShadow = false
        testWindow.animationBehavior = .none
        testWindow.orderBack(nil)
    }
    defer { other.close(); window.close() }

    for appearance in [NSAppearance.Name.darkAqua, .aqua] {
        window.appearance = NSAppearance(named: appearance)
        window.makeKey()
        try await Task.sleep(for: .milliseconds(500))
        let original = try await sampleSurfaces(window)
        // SwiftPM can stay in the background. Drive the focus environment
        // explicitly as well as asking the two test windows to exchange keys.
        for active in [false, true] {
            (active ? window : other).makeKey()
            host.rootView = MaterialRow(active: active)
            for delay in [65, 400] {
                try await Task.sleep(for: .milliseconds(delay))
                let current = try await sampleSurfaces(window)
                for i in original.indices {
                    let difference = current[i] - original[i]
                    let peak = max(abs(difference.x), abs(difference.y), abs(difference.z))
                    #expect(peak < 0.03, "\(appearance) active=\(active), after \(delay) ms, slot \(i)")
                }
            }
        }
    }
}

@MainActor @Test(.enabled(if: ProcessInfo.processInfo.environment["SLEX_UI_WINDOW_TESTS"] == "1"))
func windowGlassRestoresTheOriginalWindowOnRemoval() async throws {
    _ = NSApplication.shared
    let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 240, height: 100),
                          styleMask: [.titled], backing: .buffered, defer: false)
    window.isReleasedWhenClosed = false
    defer { window.close() }
    let base = NSColor(white: 0.3, alpha: 1)
    window.backgroundColor = base
    window.isOpaque = true
    window.titlebarAppearsTransparent = false
    let host = NSHostingView(rootView: Color.clear.slexWindowGlass())
    window.contentView = host
    window.display()
    try await Task.sleep(for: .milliseconds(150))
    let reduceTransparency = NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency
    #expect(window.isOpaque == reduceTransparency)
    #expect(window.backgroundColor.alphaComponent == (reduceTransparency ? 1 : 0))
    window.contentView = NSView()
    #expect(window.backgroundColor == base)
    #expect(window.isOpaque)
    #expect(!window.titlebarAppearsTransparent)
}
