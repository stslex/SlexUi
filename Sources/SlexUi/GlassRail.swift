import SwiftUI

/// A vertical companion to GlassTabs. IDs, hit targets and focus stay fixed
/// while the single glass selection surface travels along the rail.
public struct GlassRail: View {
    private let items: [SlexTab]
    @Binding private var selection: Int
    @FocusState private var focused: Int?
    @State private var keyboardFocus = false
    @Environment(\.slexMotion) private var motion
    @Environment(\.slexPalette) private var palette
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.accessibilityReduceTransparency) private var opaque
    private let height: CGFloat = 65
    private let shape = RoundedRectangle(cornerRadius: 19, style: .continuous)

    public init(_ items: [SlexTab], selection: Binding<Int>) {
        self.items = items
        self._selection = selection
    }

    public var body: some View {
        VStack(spacing: 0) {
            ForEach(items) { item in
                let selected = item.id == selection
                Button { keyboardFocus = NSApp.currentEvent?.type == .keyDown; selection = item.id } label: {
                    VStack(spacing: 6) {
                        Image(systemName: item.symbol)
                            .font(.system(size: 19, weight: selected ? .semibold : .regular))
                            .frame(height: 22)
                            .symbolEffect(.bounce, options: .nonRepeating.speed(1.25), value: selected)
                            .symbolEffectsRemoved(!motion.enabled || !selected)
                        Text(item.title).font(.system(size: 10, weight: selected ? .semibold : .medium))
                            .lineLimit(1).minimumScaleFactor(0.82)
                    }
                    .foregroundStyle(selected ? palette.selection : palette.secondary)
                    .animation(motion.quick, value: selected)
                    .frame(width: 68, height: height)
                    .contentShape(Rectangle())
                }
                .buttonStyle(RailPress(shape: shape))
                .focusable()
                .focused($focused, equals: item.id)
                .focusEffectDisabled()
                .overlay {
                    if focused == item.id && (keyboardFocus || contrast == .increased) {
                        shape.strokeBorder(palette.primary.opacity(contrast == .increased ? 0.9 : 0.44), lineWidth: 1.5)
                            .allowsHitTesting(false)
                    }
                }
                .help(item.title + " · " + String(item.count))
                .accessibilityLabel(item.title)
                .accessibilityValue(String(item.count))
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .background(alignment: .top) {
            if let index = items.firstIndex(where: { $0.id == selection }) {
                SelectionTravel(position: CGFloat(index)) { pose in
                    let end = CGFloat(items.count - 1)
                    let slot = min(end - pose.stretch / 2, max(pose.stretch / 2, pose.slot))
                    SlexSelection(in: shape)
                        .frame(width: 68, height: height)
                        .scaleEffect(x: 1 - 0.13 * pose.stretch, y: 1 + pose.stretch)
                        .offset(y: height * slot)
                }
                .id(items.map(\.id))
            }
        }
        .padding(4)
        .background {
            let outer = RoundedRectangle(cornerRadius: 23, style: .continuous)
            SlexGlass(in: outer)
                .shadow(color: .black.opacity(opaque ? 0 : 0.14), radius: 8, y: 3)
        }
        .onChange(of: focused) {
            keyboardFocus = focused != nil && NSApp.currentEvent?.type == .keyDown
        }
        .onChange(of: selection) { if focused != nil { focused = selection } }
        .onKeyPress(keys: [.upArrow, .downArrow, .leftArrow, .rightArrow]) { press in
            guard let index = items.firstIndex(where: { $0.id == (focused ?? selection) }) else { return .ignored }
            keyboardFocus = true
            let forward = press.key == .downArrow || press.key == .rightArrow
            let id = items[(index + (forward ? 1 : items.count - 1)) % items.count].id
            focused = id
            selection = id
            return .handled
        }
        .accessibilityElement(children: .contain)
    }
}

private struct RailPress: ButtonStyle {
    let shape: RoundedRectangle
    @Environment(\.slexMotion) private var motion
    @Environment(\.isEnabled) private var enabled
    @State private var hovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background {
                shape.fill(.primary.opacity(configuration.isPressed ? 0.115 : hovered && enabled ? 0.055 : 0))
            }
            .contentShape(Rectangle())
            .opacity(enabled ? 1 : 0.55)
            .onHover { hovered = $0 }
            .animation(motion.quick, value: hovered)
            .animation(motion.quick, value: configuration.isPressed)
    }
}
