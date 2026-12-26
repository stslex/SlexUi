import SwiftUI

public struct SlexTab: Identifiable, Sendable {
    public let id: Int
    public let title: String
    public let symbol: String
    public let count: Int

    public init(id: Int, title: String, symbol: String, count: Int) {
        self.id = id
        self.title = title
        self.symbol = symbol
        self.count = count
    }
}

extension View {
    /// Keep a page's state alive without drawing two sets of labels on top
    /// of each other. Only the newly visible content settles into place.
    public func slexTabPage(active: Bool) -> some View {
        modifier(TabPage(active: active))
    }
}

private struct TabPage: ViewModifier {
    let active: Bool
    @Environment(\.slexMotion) private var motion
    @FocusState private var containsFocus: Bool

    func body(content: Content) -> some View {
        content
            .focused($containsFocus)
            .onChange(of: active) {
                if !active && containsFocus { containsFocus = false }
            }
            .transaction(value: active) { $0.animation = nil }
            .offset(y: active || !motion.enabled ? 0 : 6)
            .animation(active ? motion.settle : nil, value: active)
            .opacity(active ? 1 : 0)
            .transaction(value: active) { $0.animation = nil }
            .disabled(!active)
            .allowsHitTesting(active)
            .accessibilityHidden(!active)
    }
}

/// Landing points for a host that shares its symbols and counters with the tab bar.
public struct SlexTabAnchors: PreferenceKey {
    public enum Part: Hashable, Sendable {
        case symbol(Int)
        case count(Int)
        case trackStart, trackEnd
    }
    public static var defaultValue: [Part: Anchor<CGPoint>] { [:] }
    public static func reduce(
        value: inout [Part: Anchor<CGPoint>], nextValue: () -> [Part: Anchor<CGPoint>]
    ) {
        value.merge(nextValue()) { _, new in new }
    }
}

/// Equal-width targets keep the pointer over the same tab as its count changes.
public struct GlassTabs: View {
    @Environment(\.slexMotion) private var motion
    @Environment(\.slexPalette) private var palette
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.layoutDirection) private var direction
    @FocusState private var focused: Int?
    @State private var keyboardFocus = false
    private let items: [SlexTab]
    @Binding private var selection: Int

    public init(_ items: [SlexTab], selection: Binding<Int>) {
        self.items = items
        self._selection = selection
    }

    public var body: some View {
        GlassTrack(
            ids: items.map(\.id), slot: items.firstIndex { $0.id == selection },
            height: SlexMetrics.control
        ) { width in
            ForEach(items) { item in
                let selected = item.id == selection
                Button {
                    keyboardFocus = NSApp.currentEvent?.type == .keyDown
                    if !selected { selection = item.id }
                } label: {
                    label(item, selected, icon: width >= 115)
                        .lineLimit(1)
                        .frame(width: width, height: SlexMetrics.control)
                        .contentShape(Rectangle())
                }
                .buttonStyle(ControlPressStyle())
                .focusable()
                .focused($focused, equals: item.id)
                .focusEffectDisabled()
                .overlay {
                    if focused == item.id && (keyboardFocus || contrast == .increased) {
                        Capsule()
                            .strokeBorder(palette.primary.opacity(contrast == .increased ? 0.8 : 0.36), lineWidth: 1.5)
                            .background(!selected ? palette.primary.opacity(0.065) : .clear, in: Capsule())
                            .allowsHitTesting(false)
                            .accessibilityHidden(true)
                    }
                }
                .accessibilityLabel(item.title)
                .accessibilityValue(String(item.count))
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .onChange(of: focused) {
            keyboardFocus = focused != nil && NSApp.currentEvent?.type == .keyDown
        }
        .onChange(of: selection) {
            if focused != nil && focused != selection { focused = selection }
        }
        .onKeyPress(keys: [.leftArrow, .rightArrow]) { press in
            guard let index = items.firstIndex(where: { $0.id == (focused ?? selection) }) else {
                return .ignored
            }
            keyboardFocus = true
            let forward = (press.key == .rightArrow) == (direction == .leftToRight)
            let next = (index + (forward ? 1 : items.count - 1)) % items.count
            focused = items[next].id
            selection = items[next].id
            return .handled
        }
        .transformAnchorPreference(key: SlexTabAnchors.self, value: .topLeading) { $0[.trackStart] = $1 }
        .transformAnchorPreference(key: SlexTabAnchors.self, value: .bottomTrailing) { $0[.trackEnd] = $1 }
        .accessibilityElement(children: .contain)
    }

    private func label(_ item: SlexTab, _ selected: Bool, icon: Bool) -> some View {
        HStack(spacing: 6) {
            if icon {
                Image(systemName: item.symbol)
                    .font(.system(size: 13, weight: .medium))
                    .symbolEffect(.bounce, options: .nonRepeating.speed(1.3), value: selected)
                    .symbolEffectsRemoved(!motion.enabled || !selected)
                    .anchorPreference(key: SlexTabAnchors.self, value: .center) { [.symbol(item.id): $0] }
            }
            Text(item.title).font(.system(size: 13, weight: .medium))
            CountText(item.count)
                .font(SlexType.badge)
                .padding(.horizontal, 5).frame(minWidth: 18, minHeight: 17)
                .background(.primary.opacity(0.075), in: Capsule())
                .anchorPreference(key: SlexTabAnchors.self, value: .center) { [.count(item.id): $0] }
        }
        .foregroundStyle(selected ? palette.selection : palette.primary)
    }
}

/// The same moving surface and equal hit targets for tabs and ordinary value pickers.
struct GlassTrack<ID: Hashable, Content: View>: View {
    let ids: [ID]
    let slot: Int?
    let height: CGFloat
    @ViewBuilder let content: (CGFloat) -> Content
    @Environment(\.slexPalette) private var palette
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceTransparency) private var opaque
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.layoutDirection) private var direction

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width / CGFloat(max(1, ids.count))
            if let slot {
                GlassSelection(
                    position: CGFloat(direction == .rightToLeft ? ids.count - slot - 1 : slot),
                    width: width, trackWidth: proxy.size.width,
                    height: proxy.size.height, opaque: opaque, outlined: contrast == .increased
                )
                // Changing the available choices is a new layout, not a selection change.
                .id(ids)
                .environment(\.layoutDirection, .leftToRight)
                .frame(width: proxy.size.width, height: proxy.size.height)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
            HStack(spacing: 0) { content(width) }
        }
        .frame(height: height)
        .padding(3)
        .background(palette.primary.opacity(scheme == .dark ? 0.07 : 0.115), in: Capsule())
        .clipShape(Capsule())
        // A form may animate the insertion of the next row. Never interpolate
        // the position of this track's children a second time in that transaction.
        .transaction { $0.animation = nil }
    }
}

private struct GlassSelection: View {
    let position: CGFloat
    let width: CGFloat
    let trackWidth: CGFloat
    let height: CGFloat
    let opaque: Bool
    let outlined: Bool

    var body: some View {
        SelectionTravel(position: position) { pose in
            let span = min(trackWidth, width * (1 + pose.stretch))
            let center = min(trackWidth - span / 2, max(span / 2, width * (pose.slot + 0.5)))
            Capsule()
                .fill(.white.opacity(opaque ? 0 : 0.12))
                .frame(width: width, height: height)
                .modifier(ControlSurface(opaque: opaque, outlined: outlined))
                .scaleEffect(x: span / max(1, width), y: 1 - pose.stretch * 0.2)
                .offset(x: center - trackWidth / 2)
        }
    }
}
