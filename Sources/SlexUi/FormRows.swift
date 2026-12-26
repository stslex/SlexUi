import SwiftUI

/// A neutral on-state for native switches. Keep status colors for status.
public struct SlexToggleStyle: ToggleStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        Toggle(configuration)
            .toggleStyle(.switch)
            .tint(SlexInk.graphite)
    }
}

/// One full-width label beside a real macOS switch. The two targets are
/// siblings so the native drag, keyboard and VoiceOver actions run only once.
public struct SlexSwitchStyle: ToggleStyle {
    private let height: CGFloat
    private let inset: CGFloat

    public init(height: CGFloat = SlexMetrics.formRow, inset: CGFloat = SlexMetrics.inset) {
        self.height = height
        self.inset = inset
    }

    public func makeBody(configuration: Configuration) -> some View {
        ZStack(alignment: .trailing) {
            Button {
                configuration.isOn.toggle()
            } label: {
                configuration.label
                    .padding(.leading, inset)
                    .padding(.trailing, inset + 48)
                    .frame(maxWidth: .infinity, minHeight: height, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(SlexActionStyle(.row))
            .focusable(false)
            .accessibilityHidden(true)

            Toggle(configuration)
                .toggleStyle(SlexToggleStyle())
                .labelsHidden()
                .fixedSize()
                .padding(.trailing, inset)
        }
    }
}

/// Set the row's layout and its hit area together, inside the button label.
public struct SlexRowButton<Label: View>: View {
    private let height: CGFloat
    private let inset: CGFloat
    private let action: () -> Void
    private let label: Label

    public init(
        height: CGFloat = SlexMetrics.control, inset: CGFloat = 0, action: @escaping () -> Void,
        @ViewBuilder label: () -> Label
    ) {
        self.height = height
        self.inset = inset
        self.action = action
        self.label = label()
    }

    public var body: some View {
        Button(action: action) {
            label
                .padding(.horizontal, inset)
                .frame(maxWidth: .infinity, minHeight: height, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(SlexActionStyle(.row))
    }
}

extension EnvironmentValues {
    // When the parent owns the outline, adjoining highlights meet at the divider.
    @Entry var slexFlushRow = false
}

extension ContainerValues {
    @Entry fileprivate var fillsFormRow = false
}

private struct RowSurface: ViewModifier {
    @Environment(\.slexMotion) private var motion
    let fill: Color

    func body(content: Content) -> some View {
        content
            .environment(\.slexFlushRow, true)
            .clipShape(SlexMetrics.rowShape)
            .background {
                SlexMetrics.rowShape.fill(fill)
                    .animation(motion.disclosure, value: fill)
                    .allowsHitTesting(false)
            }
    }
}

extension View {
    /// Share a single outline between a row's header, selection and expanded details.
    public func slexRowSurface(_ fill: Color = .clear) -> some View {
        modifier(RowSurface(fill: fill))
    }

    /// Let an interactive row own the insets so the whole row handles clicks.
    public func slexFullRow() -> some View {
        environment(\.slexFlushRow, true)
            .containerValue(\.fillsFormRow, true)
    }
}

public struct SlexFormRows<Content: View>: View {
    private let content: Content

    public init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    public var body: some View {
        Group(subviews: content) { items in
            VStack(spacing: 0) {
                ForEach(items) { item in
                    if item.id != items.first?.id {
                        SlexDivider().padding(.horizontal, SlexMetrics.inset)
                    }
                    if item.containerValues.fillsFormRow {
                        item
                    } else {
                        item.frame(maxWidth: .infinity, minHeight: SlexMetrics.control, alignment: .leading)
                            .padding(.vertical, (SlexMetrics.formRow - SlexMetrics.control) / 2)
                            .padding(.horizontal, SlexMetrics.inset)
                    }
                }
            }
        }
        .toggleStyle(SlexSwitchStyle())
    }
}
