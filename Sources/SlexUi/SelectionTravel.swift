import SwiftUI

struct SelectionPose: Equatable {
    var slot: CGFloat
    var stretch: CGFloat = 0
}

/// A new flight starts at the last displayed position, even on a quick reversal.
/// Keep the old selection until the first sample after an idle period.
struct SelectionFlight {
    let start: Date
    let track: KeyframeTimeline<SelectionPose>

    init(at date: Date, from pose: SelectionPose, to destination: CGFloat) {
        start = date
        let peak = 0.24 * min(1.5, abs(destination - pose.slot))
        track = KeyframeTimeline(initialValue: pose) {
            KeyframeTrack(\.slot) {
                CubicKeyframe(destination, duration: 0.32, startVelocity: 0, endVelocity: 0)
            }
            KeyframeTrack(\.stretch) {
                CubicKeyframe(peak, duration: 0.15, endVelocity: 0)
                CubicKeyframe(-0.045, duration: 0.17, endVelocity: 0)
                CubicKeyframe(0, duration: 0.15, endVelocity: 0)
            }
        }
    }

    func pose(at date: Date) -> SelectionPose {
        track.value(time: min(track.duration, max(0, date.timeIntervalSince(start))))
    }
}

struct SelectionTravel<Plate: View>: View {
    let position: CGFloat
    @ViewBuilder let plate: (SelectionPose) -> Plate
    @Environment(\.slexMotion) private var motion
    @State private var restingSlot: CGFloat?
    @State private var flight: SelectionFlight?

    var body: some View {
        TimelineView(.animation(paused: flight == nil || !motion.enabled)) { context in
            let rest = SelectionPose(slot: restingSlot ?? position)
            plate(motion.enabled ? flight?.pose(at: context.date) ?? rest : SelectionPose(slot: position))
        }
        .onChange(of: position, initial: true) { previous, next in
            restingSlot = next
            guard motion.enabled, previous != next else { return }
            let now = Date()
            let from = flight?.pose(at: now) ?? SelectionPose(slot: previous)
            flight = SelectionFlight(at: now, from: from, to: next)
        }
        .onChange(of: motion.enabled) { flight = nil }
        .task(id: flight?.start) {
            guard let current = flight else { return }
            do { try await Task.sleep(for: .seconds(current.track.duration)) } catch { return }
            if current.start == flight?.start { flight = nil }
        }
        .transaction { $0.animation = nil }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// Place behind a fixed-height stack using .background(alignment: .top).
/// An offset keeps hit testing and the layout of every row independent of motion.
public struct SlexListSelection: View {
    private let index: Int
    private let rowHeight: CGFloat
    private let spacing: CGFloat
    @Environment(\.slexPalette) private var palette
    @Environment(\.colorSchemeContrast) private var contrast

    public init(index: Int, rowHeight: CGFloat, spacing: CGFloat = 0) {
        self.index = index
        self.rowHeight = rowHeight
        self.spacing = spacing
    }

    public var body: some View {
        SelectionTravel(position: CGFloat(index)) { pose in
            let shape = SlexMetrics.rowShape
            SlexGlass(in: shape, tint: palette.selection.opacity(0.06))
                .overlay(shape.strokeBorder(palette.selection.opacity(contrast == .increased ? 0.62 : 0.14)))
                .frame(height: rowHeight)
                .scaleEffect(x: 1 - pose.stretch * 0.04, y: 1 + pose.stretch * 0.36)
                .offset(y: pose.slot * (rowHeight + spacing))
        }
        .frame(height: rowHeight)
    }
}
