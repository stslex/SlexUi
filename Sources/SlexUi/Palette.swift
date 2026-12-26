import SwiftUI

/// Label colors belong to the window's appearance. In particular, a material
/// changing vibrancy when the window resigns key must not recolor the text.
public struct SlexPalette: Equatable, Sendable {
    public let primary: Color
    public let secondary: Color
    public let selection: Color

    public init(scheme: ColorScheme, contrast: ColorSchemeContrast, selectionTint: Color? = nil) {
        let dark = scheme == .dark
        let strong = contrast == .increased
        primary = strong ? (dark ? .white : .black) : Color(white: dark ? 0.94 : 0.105)
        secondary = Color(white: strong ? (dark ? 0.88 : 0.20) : (dark ? 0.73 : 0.345))
        selection = strong ? primary : (selectionTint ?? primary)
    }
}

extension EnvironmentValues {
    @Entry fileprivate var slexWindowPalette: SlexPalette?
    public var slexPalette: SlexPalette {
        slexWindowPalette ?? SlexPalette(scheme: colorScheme, contrast: colorSchemeContrast)
    }
}

extension View {
    /// Resolve once per window, before a sidebar or glass can override local styling.
    public func slexTheme(selection: Color? = nil) -> some View { modifier(SlexTheme(selection: selection)) }
}

private struct SlexTheme: ViewModifier {
    let selection: Color?
    @Environment(\.slexPalette) private var inherited
    @Environment(\.colorScheme) private var scheme
    @Environment(\.colorSchemeContrast) private var contrast
    private var palette: SlexPalette {
        guard let selection else { return inherited }
        return SlexPalette(scheme: scheme, contrast: contrast, selectionTint: selection)
    }

    func body(content: Content) -> some View {
        content.foregroundStyle(palette.primary)
            .environment(\.slexWindowPalette, palette)
            .transaction(value: palette) { $0.animation = nil }
    }
}

private struct DetailInk: ShapeStyle {
    func resolve(in environment: EnvironmentValues) -> Color {
        environment.slexPalette.secondary
    }
}

/// Semantic inks for small symbols and short text on window and popover materials.
public enum SlexInk {
    // Set on detail labels only. Setting a second foreground style on an entire
    // form would also override AppKit's checkboxes, dividers and SF Symbol fills.
    public static var secondary: some ShapeStyle { DetailInk() }
    public static let graphite = adaptive(0x50545c, 0x848994)
    public static let accent = adaptive(0x2c2d31, 0xededf0)
    public static let positive = adaptive(0x137543, 0x60dea0)
    public static let caution = adaptive(0xa34b00, 0xffb35d)
    public static let critical = adaptive(0xc42739, 0xff828b)
    public static let review = adaptive(0x7343c8, 0xc3a0ff)
    public static let teal = adaptive(0x006f78, 0x64d9da)

    private static func srgb(_ rgb: Int) -> NSColor {
        NSColor(
            srgbRed: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
            blue: CGFloat(rgb & 255) / 255, alpha: 1)
    }

    private static func adaptive(_ light: Int, _ dark: Int) -> Color {
        Color(
            nsColor: NSColor(name: nil) { appearance in
                srgb(appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light)
            })
    }
}
