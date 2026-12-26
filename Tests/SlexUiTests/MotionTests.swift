import SwiftUI
import Testing
@testable import SlexUi

@Test func firstClickAfterRestAndRedirect() {
    let now = Date(timeIntervalSinceReferenceDate: 5)
    let initial = SelectionPose(slot: 0)
    let flight = SelectionFlight(at: now, from: initial, to: 4)
    #expect(flight.pose(at: now) == initial)
    let midway = now.addingTimeInterval(0.13)
    let shown = flight.pose(at: midway)
    #expect(shown.slot > 0 && shown.slot < 4)
    #expect(shown.stretch > 0)
    let reverse = SelectionFlight(at: midway, from: shown, to: 0)
    #expect(reverse.pose(at: midway) == shown)
    let returned = reverse.pose(at: now.addingTimeInterval(1))
    let landed = flight.pose(at: now.addingTimeInterval(5))
    #expect(abs(returned.slot) < 1e-8 && abs(returned.stretch) < 1e-8)
    #expect(abs(landed.slot - 4) < 1e-8 && abs(landed.stretch) < 1e-8)
}

@Test func motionOptOut() {
    let reduced = SlexMotion(enabled: false)
    #expect(reduced.quick == nil && reduced.settle == nil)
    #expect(reduced.disclosure == nil && reduced.emphasis == nil)
}

@Test func highContrastRetainsReadableSelection() {
    for scheme in [ColorScheme.dark, .light] {
        let neutral = SlexPalette(scheme: scheme, contrast: .standard)
        #expect(neutral.primary == neutral.selection)
        #expect(SlexPalette(scheme: scheme, contrast: .standard, selectionTint: .purple).selection == .purple)
        let strong = SlexPalette(scheme: scheme, contrast: .increased, selectionTint: .purple)
        #expect(strong.primary == strong.selection)
    }
}

@Test func ringHandlesEmptyValues() {
    let ring = RingSegments(fraction: 0, count: 6, firstCenter: .zero, gap: .degrees(8), lineWidth: 4, cornerRadius: 2)
    let bounds = CGRect(x: 0, y: 0, width: 48, height: 48)
    #expect(ring.path(in: bounds).isEmpty)
    #expect(!ring.track.path(in: bounds).isEmpty)
    #expect(ring.track.path(in: .zero).isEmpty)
}
