# SlexUi

SwiftUI controls for macOS 26+ with Swift 6.2. Neutral glass, semantic status colors and interruptible motion. No external dependencies.

## Quick start

Add the following dependency to Package.swift and the product to your target.

~~~swift
.package(url: "https://github.com/stslex/SlexUi.git", exact: "1.2.0")
.product(name: "SlexUi", package: "SlexUi")
~~~

From the package root, run `swift test` and `swift run DesignGallery`. With a graphical session, run `SLEX_UI_WINDOW_TESTS=1 swift test` to sample the selection after a five-second pause and a reversal, and to compare control colors through focus transitions in both appearances. The color test uses ScreenCaptureKit for its own test window only. The [gallery](Sources/DesignGallery/DesignGallery.swift) uses an in-memory video queue. Switch between the queue and actions, try successive clicks on the rail and change the theme or motion setting.

~~~swift
import SlexUi
import SwiftUI

struct LibraryTabs: View {
    @State private var page = 0

    var body: some View {
        GlassTabs([
            SlexTab(id: 0, title: "Albums", symbol: "square.stack", count: 12),
            SlexTab(id: 1, title: "Favorites", symbol: "heart", count: 3),
        ], selection: $page)
        .accessibilityLabel("Library")
        .padding(SlexMetrics.inset)
        .slexTheme()
    }
}
~~~

## Where to make a change

| Source | Scope |
| --- | --- |
| [Palette.swift](Sources/SlexUi/Palette.swift) | `SlexPalette` resolves text and selection per appearance. Pass `.slexTheme(selection: .indigo)` on a window or subtree for an app-specific selection. Increased contrast prioritizes legibility. `SlexInk` holds adaptive status colors. The app maps its own states to inks and SF Symbols. |
| [Foundation.swift](Sources/SlexUi/Foundation.swift) | `SlexMetrics` sets spacing, sizes and contours. `SlexType` sets fonts. `SlexMotion` names timing for feedback and disclosure. |
| [GlassMaterial.swift](Sources/SlexUi/GlassMaterial.swift) | The optional window backdrop blurs content behind the window. Controls sample the current window. Only their backing materials stay active during a focus change. |
| [Surfaces.swift](Sources/SlexUi/Surfaces.swift) | `SlexGlass` owns the material and opaque fallback. `ControlSurface` adds edge light. `StatusGlyph`, `ProgressRing`, `ActivityRing` and `RingSegments` own indicator geometry. |
| [SelectionTravel.swift](Sources/SlexUi/SelectionTravel.swift) | `SelectionFlight` sets the duration and stretch keyframes for rail, tabs, segments and list selection. `SelectionTravel` samples the current pose on a reversal and pauses when settled. |
| [GlassRail](Sources/SlexUi/GlassRail.swift), [GlassTabs](Sources/SlexUi/GlassTabs.swift), [GlassSegments](Sources/SlexUi/GlassSegments.swift) | Targets, keyboard handling, focus and icon treatment. Use `GlassRail(items, selection: $page)` for vertical navigation with the same items as GlassTabs. Pass localized labels, unique IDs and counts. |
| [SlexActionStyle.swift](Sources/SlexUi/SlexActionStyle.swift) | Action roles, hover lift, press scale and disabled opacity. A host supplies labels, shortcuts, confirmation and callbacks. |
| [FormRows](Sources/SlexUi/FormRows.swift), [DisclosureContent](Sources/SlexUi/DisclosureContent.swift), [DisclosureRowLabel](Sources/SlexUi/DisclosureRowLabel.swift), [DisclosureScroll](Sources/SlexUi/DisclosureScroll.swift) | Form insets, full-width switch targets, row layout, expansion and automatic reveal. |

Use the [Controls example](Sources/DesignGallery/DesignGallery.swift) for `SlexListSelection`. Place it in the top-aligned background of a stack of equal-height rows. Pass the selected **index** and the same row height and spacing. Omit the selection when no row matches. Keep application data, validation and page layout in the host.

~~~swift
Button(role: .destructive, action: remove) {
    Label("Remove", systemImage: "trash")
}.buttonStyle(SlexActionStyle(.destructive))

Button(action: save) {
    Label("Save", systemImage: "checkmark")
}.buttonStyle(SlexActionStyle(.prominent)).disabled(!hasChanges)
~~~

## Components

Apply `.slexTheme()` to the content of each window, above split views and materials. The palette follows the window's light or dark appearance and Increase Contrast. Text keeps its colors as the window gains and loses focus. Use `SlexInk.secondary` on detail labels and `@Environment(\.slexPalette)` for custom controls. `SlexDivider()` draws a one-pixel separator.

| Use | Components and intent |
| --- | --- |
| Navigation | `GlassTabs` moves a single glass highlight between stable integer IDs. The highlight stretches during travel while hit targets stay fixed. Give it two or three short titles. Symbols disappear together when space is limited. |
| Single selection | `GlassSegments("Size", choices: [(0, "Small"), (1, "Large")], selection: $size)` uses the same sliding highlight with short text labels. Use stable IDs and a binding. Left and right arrow keys move the selection. |
| Actions | Use `.buttonStyle(SlexActionStyle())` for a glass button with a label and an optional SF Symbol. Use `.prominent` for the main action, `.icon` for a toolbar symbol and `.row` for a clickable row. A destructive button role changes the symbol, text and rim tint. Prominent actions use a stronger translucent tint and weight. Their ink stays adaptive in both appearances. |
| Commands | `GlassBar` groups related controls on one material. Use `ControlPressStyle` with 32 pt labels. Give icon buttons an accessibility label. |
| Forms | `SlexFormRows` separates and aligns fields. Clip the outer group once with `.clipShape(SlexMetrics.formShape)` so adjacent highlights meet at the divider. Apply `.slexFullRow()` to a direct child that owns its insets. Use this on a `Toggle` for a 40 pt row with a clickable label and a native switch. Use `SlexSwitchStyle(height:inset:)` outside a form. For a standard toggle that retains its system form layout, apply `.toggleStyle(SlexToggleStyle())`. Both use the graphite tint from Palette.swift. |
| Lists | Put `DisclosureRowLabel` inside `SlexRowButton(inset:)`. Include padding in the label so blank space responds to clicks. Place links, switches and other actions outside that button. Use `.slexRowSurface(fill)` on the stack enclosing a standalone row and its details. Use `SlexMetrics.rowShape` for the focus ring. The caller owns expansion and its accessibility value. Wrap the details in `DisclosureContent(expanded:)` to animate height changes while keeping the summary still. Set `expandable: false` for static rows and `running: true` for visible, active work. Provide the reason for action in text. |
| State | `StatusGlyph` uses SF Symbols. Pair `SlexInk` colors with distinct symbols and labels. Keep decorative symbols hidden from VoiceOver. |
| Progress | `ProgressRing` takes a fraction and arbitrary center content. Pass `segments:` for equal steps. For custom artwork, `RingSegments` provides a filled shape with a matching `.track`. Set the first segment’s center angle, gap, width and corner radius. Provide a numeric equivalent. Use `CountText` for changing integers and `ActivityRing` while the duration is unknown. |
| Sizing | `SlexMetrics` provides a 16 pt inset, 8 pt gap and 52/40 pt rows with 30/24 pt glyphs. `SlexType` uses system type, rounded headings and monospaced IDs. |

For a translucent desktop window, apply `.slexWindowGlass()` once at the window root. Place it outside any page transition so switching tabs leaves the backdrop in place. The modifier sets a clear background and transparent title bar, then restores the window settings when detached. A full-size opaque view on top will hide the blur. Prefer a low-opacity neutral tint for reading areas. Standard popovers can keep their existing material.

~~~swift
Window("Library", id: "library") {
    LibraryView()
        .slexTheme()
        .slexWindowGlass()
}
~~~

Use `SlexGlass(in:tint:)` as a control background, `SlexSelection(in:)` for a selected item with variable width and `SlexListSelection` for moving between fixed rows. The window uses one AppKit effect with `.behindWindow`. Controls use `.withinWindow` and draw semantic tints separately. Both use the active material appearance so their tint stays stable when focus changes. Labels, keyboard focus and pointer handling still belong to the controls. Reduce Transparency uses an opaque background. Increase Contrast adds outlines.


## Motion

Read `@Environment(\.slexMotion) private var motion` in the view that owns the interaction. Set `.slexMotion(false)` on its parent to opt out. System Reduce Motion takes precedence. Animate the specific value that changed, preserving IDs through refreshes.

| Token | Use |
| --- | --- |
| `quick` · 120 ms | Pointer feedback and label color |
| `settle` · 210 ms | Scrolling, digits and layout. Use `reveal` for independent overlays. |
| `emphasis` · 290 ms | Spring for symbols and progress |
| `disclosure` · 300 ms | Reveal or collapse content and rotate its chevron together. |

Use a stack with zero spacing for the header and `DisclosureContent`. Put spacing inside the expanding content. Apply `.slexRevealOnExpansion(isOpen)` to the stack and `.slexDisclosureScroll()` to the enclosing vertical scroll view. Pass `reader:` if you already have a `ScrollViewReader` and `active:` for pages that stay mounted offscreen. The view scrolls only far enough to reveal the expanded group. If it is taller than the viewport, the header stays at the top. Manual scrolling cancels a pending reveal.

`GlassTabs` and `GlassSegments` move the selection in 320 ms. The leading edge stretches during travel and both edges settle by 470 ms. The buttons retain their original hit areas throughout. A second click redirects the highlight from its current position. Reordering or hiding choices resets the track to the current ID. With motion disabled the new selection appears immediately.

For pages that should keep their state, place one view per stable tab ID in a `ZStack`. Apply `.slexTabPage(active: page.id == selection)` to each page. Only the active page receives input or appears in the accessibility tree. The stack reserves space for the tallest page.

Check light and dark appearances, keyboard navigation, narrow layouts and long labels. Check reduced motion and increased contrast on the host. A busy indicator should stop once work finishes.

## Local development and releases

1. Try a change in a local checkout. For example, adjust the slot keyframe duration in SelectionFlight, then run `swift test` and `swift run DesignGallery`. Click after five seconds of rest, then redirect midway. Check the indicator, arrows, focus, hover, pressed and disabled states. Repeat in light and dark with Reduce Motion, Reduce Transparency and Increase Contrast.
2. To preview unpublished changes from a SwiftPM app, run `swift package edit SlexUi --path /absolute/path/to/SlexUi` in the app package. Build and exercise its debug target. Run `swift package unedit SlexUi` to return to the pinned source. Keep local overrides out of commits.
3. Ship tests, examples and docs with component changes. Build the gallery and a clean consumer, then tag the tested commit using semantic versioning and publish release notes. Breaking API changes require a major version.
4. In each consumer change the exact package version, run `swift package resolve`, review the diff of Package.resolved and rebuild both configurations. Commit both manifest and lockfile. To roll back, restore both from the previous working revision and resolve again.

## License

[MIT](LICENSE). Based on the SwiftUI library originally developed for [Ryoku Sprint](https://github.com/stslex/ryoku-sprint).
