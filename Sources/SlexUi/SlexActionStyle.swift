import SwiftUI

/// Glass actions for toolbars and forms. Use .row for navigation or disclosures
/// already sitting on a material, and a destructive Button role for removal.
public struct SlexActionStyle: ButtonStyle {
    public enum Kind: Sendable { case regular, prominent, destructive, icon, row }
    private let kind: Kind

    public init(_ kind: Kind = .regular) { self.kind = kind }

    public func makeBody(configuration: Configuration) -> some View {
        Action(kind: kind, configuration: configuration)
    }

    private struct Action: View {
        let kind: Kind
        let configuration: ButtonStyleConfiguration
        @Environment(\.controlSize) private var size
        @Environment(\.isEnabled) private var enabled
        @Environment(\.slexMotion) private var motion
        @Environment(\.colorScheme) private var scheme
        @Environment(\.slexPalette) private var palette
        @Environment(\.colorSchemeContrast) private var contrast
        @Environment(\.accessibilityReduceTransparency) private var opaque
        @Environment(\.slexFlushRow) private var flushRow
        @State private var hovered = false

        private var hot: Bool { enabled && hovered }
        private var down: Bool { enabled && configuration.isPressed }
        private var prominent: Bool { kind == .prominent }
        private var destructive: Bool { kind == .destructive || configuration.role == .destructive }
        private var accent: Color { destructive ? SlexInk.critical : SlexInk.accent }
        private var compact: Bool { size == .small || size == .mini }
        private var ink: Color {
            if prominent { return scheme == .dark ? .black : .white }
            return destructive || kind == .icon ? accent : palette.primary
        }

        var body: some View {
            Group {
                if kind == .row {
                    configuration.label
                        .slexTheme()
                        .background {
                            let fill = accent.opacity(down ? 0.13 : hot ? 0.065 : 0)
                            if flushRow {
                                Rectangle().fill(fill)
                            } else {
                                SlexMetrics.rowShape.fill(fill)
                            }
                        }
                        .contentShape(Rectangle())
                } else {
                    configuration.label
                        .labelStyle(ActionLabel(color: prominent ? ink : accent, iconOnly: kind == .icon))
                        .font(.system(size: compact ? 12 : 13, weight: prominent ? .semibold : .medium))
                        .foregroundStyle(ink)
                        .symbolEffect(.bounce, options: .nonRepeating.speed(1.25), value: hot)
                        .symbolEffectsRemoved(!motion.enabled || !hot)
                        .padding(.horizontal, kind == .icon ? 0 : compact ? 10 : 16)
                        .frame(width: kind == .icon ? SlexMetrics.control : nil)
                        .frame(minHeight: compact || kind == .icon ? SlexMetrics.control : 36)
                        .background { surface }
                        .scaleEffect(motion.enabled ? (down ? 0.955 : hot ? 1.025 : 1) : 1)
                        .offset(y: motion.enabled && hot && !down ? -1 : 0)
                        .contentShape(Rectangle())
                }
            }
            .opacity(enabled ? 1 : contrast == .increased ? 0.72 : 0.52)
            .animation(motion.settle, value: hot)
            .animation(down ? motion.quick : motion.emphasis, value: down)
            .onHover { hovered = $0 }
        }

        private var surface: some View {
            let shape = RoundedRectangle(cornerRadius: destructive ? 11 : (compact || kind == .icon ? 16 : 18), style: .circular)
            let tint = prominent ? accent : accent.opacity(destructive ? 0.09 : 0.045)
            return SlexGlass(in: shape, tint: tint)
                .overlay {
                    if !opaque {
                        shape.fill(
                            LinearGradient(
                                colors: [
                                    .white.opacity(prominent ? 0.12 : scheme == .dark ? 0.10 : 0.42),
                                    .clear,
                                ],
                                startPoint: .top, endPoint: .bottom)
                        )
                    }
                    shape.fill((down ? Color.black : accent).opacity(down ? 0.13 : hot ? 0.09 : 0))
                    shape.strokeBorder(
                        (contrast == .increased ? palette.primary : accent)
                            .opacity(contrast == .increased ? 0.7 : hot ? 0.38 : 0.16),
                        lineWidth: contrast == .increased ? 1.5 : 0.8)
                }
                .clipShape(shape)
                .shadow(
                    color: .black.opacity(down || opaque ? 0 : hot ? 0.15 : 0.08), radius: hot ? 4 : 2,
                    y: hot ? 2 : 1
                )
                .allowsHitTesting(false)
        }
    }

    private struct ActionLabel: LabelStyle {
        let color: Color
        let iconOnly: Bool
        func makeBody(configuration: Configuration) -> some View {
            HStack(spacing: 5) {
                configuration.icon.foregroundStyle(color).fontWeight(.semibold)
                if !iconOnly { configuration.title }
            }
        }
    }
}
