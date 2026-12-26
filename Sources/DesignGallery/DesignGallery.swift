import SlexUi
import SwiftUI

@main
struct DesignGallery: App {
    var body: some Scene {
        Window("SlexUi", id: "gallery") {
            Gallery().frame(width: 600, height: 506)
        }.windowResizability(.contentSize)
    }
}

private struct Gallery: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var systemReduction
    @State private var page = 0
    @State private var appearance: ColorScheme?
    @State private var reduceMotion = false

    var body: some View {
        VStack(spacing: SlexMetrics.inset) {
            HStack(alignment: .top, spacing: 20) {
                GlassRail([
                    SlexTab(id: 0, title: "Экспорт", symbol: "film.stack", count: 5),
                    SlexTab(id: 1, title: "Действия", symbol: "slider.horizontal.3", count: 3)
                ], selection: $page)
                ZStack {
                    VStack(spacing: 16) { RenderQueue() }.slexTabPage(active: page == 0)
                    Controls().slexTabPage(active: page == 1)
                }
            }
            SlexDivider()
            HStack(spacing: 12) {
                Toggle(
                    "Тёмная тема",
                    isOn: Binding(
                        get: { (appearance ?? scheme) == .dark },
                        set: { appearance = $0 ? .dark : .light }
                    ))
                Toggle("Уменьшить движение", isOn: systemReduction ? .constant(true) : $reduceMotion)
                    .disabled(systemReduction)
            }
            .toggleStyle(SlexSwitchStyle(height: SlexMetrics.control, inset: 8))
            .controlSize(.small)
        }
        .padding(SlexMetrics.inset)
        .slexTheme()
        .slexMotion(!reduceMotion)
        .slexWindowGlass()
        .preferredColorScheme(appearance)
    }
}

/// Simulates an export queue entirely in memory.
private struct RenderQueue: View {
    @State private var tab = 0
    @State private var expanded: Int?
    @State private var playing = false
    @State private var progress = 240
    private let clips = [
        ("Свет над Невой", "00:42", "4K"), ("Развод мостов", "01:06", "4K"),
        ("Белые ночи", "00:58", "4K"), ("Первый трамвай", "00:26", "1080p"),
        ("Утро на набережной", "00:34", "1080p"),
    ]
    private var done: Int { progress / 100 }
    private var finished: Bool { done == clips.count }
    private var visible: [Int] {
        clips.indices.filter { tab == 0 || (tab == 1 ? $0 >= done : $0 < done) }
    }

    var body: some View {
        HStack(spacing: 12) {
            ProgressRing(
                value: Double(progress) / Double(clips.count * 100),
                tint: finished ? SlexInk.positive : SlexInk.accent,
                segments: clips.count
            ) {
                HStack(spacing: 0) {
                    CountText(progress / clips.count)
                    Text("%")
                }.font(SlexType.badge)
            }.frame(width: 48, height: 48)
            VStack(alignment: .leading, spacing: 3) {
                Text("Экспорт видео").font(SlexType.title)
                Text("Демо · Готово \(done) из \(clips.count)").font(SlexType.detail)
                    .foregroundStyle(SlexInk.secondary)
            }
            Spacer()
            GlassBar {
                Button {
                    if finished {
                        progress = 0
                        tab = 0
                    }
                    playing.toggle()
                } label: {
                    Image(systemName: playing ? "pause.fill" : "play.fill").frame(width: 34, height: 32)
                }.buttonStyle(ControlPressStyle(active: playing)).accessibilityLabel(
                    playing ? "Пауза" : "Запустить")
                Button {
                    playing = false
                    progress = 240
                    tab = 0
                    expanded = nil
                } label: {
                    Image(systemName: "arrow.counterclockwise").frame(width: 34, height: 32)
                }.buttonStyle(ControlPressStyle()).accessibilityLabel("Сбросить демо")
            }
        }
        .task(id: playing) {
            while playing && !Task.isCancelled {
                do { try await Task.sleep(for: .milliseconds(350)) } catch { return }
                progress = min(progress + 5, clips.count * 100)
                if finished { playing = false }
            }
        }
        GlassTabs(
            [
                SlexTab(id: 0, title: "Все", symbol: "film", count: clips.count),
                SlexTab(id: 1, title: "Осталось", symbol: "clock", count: clips.count - done),
                SlexTab(id: 2, title: "Готово", symbol: "checkmark", count: done),
            ], selection: $tab)
        ScrollView {
            VStack(spacing: 2) {
                ForEach(visible, id: \.self) { index in row(index) }
            }
        }
        .slexDisclosureScroll()
        .overlay {
            if visible.isEmpty {
                ContentUnavailableView(
                    tab == 1 ? "Очередь пуста" : "Готовых видео пока нет", systemImage: "film.stack")
            }
        }
    }

    private func row(_ index: Int) -> some View {
        let open = expanded == index
        let (title, duration, resolution) = clips[index]
        let complete = index < done
        let current = index == done
        let glyph = complete ? "checkmark" : current ? (playing ? "waveform" : "pause.fill") : "clock"
        let state = complete ? "Готово" : current ? (playing ? "Экспорт" : "Пауза") : "В очереди"
        let tint: Color = complete ? SlexInk.positive : current ? SlexInk.accent : .secondary
        let metrics = SlexMetrics()
        let inset: CGFloat = 10
        return VStack(alignment: .leading, spacing: 0) {
            SlexRowButton(height: metrics.rowHeight, inset: inset) {
                expanded = open ? nil : index
            } label: {
                HStack(spacing: metrics.rowGap) {
                    StatusGlyph(glyph, tint: tint, size: metrics.glyphSize).accessibilityHidden(true)
                    Text(title).font(SlexType.rowTitle)
                    Spacer()
                    HStack(spacing: 0) {
                        Text(state)
                        if current {
                            CountText(progress % 100).padding(.leading, 6)
                            Text("%")
                        }
                    }.font(SlexType.detail).foregroundStyle(SlexInk.secondary)
                    DisclosureMark(expanded: open).foregroundStyle(SlexInk.secondary)
                }
            }
            .accessibilityValue(open ? "Развёрнуто" : "Свёрнуто")
            DisclosureContent(expanded: open) {
                Text("\(duration)  ·  \(resolution)  ·  HEVC")
                    .font(SlexType.detail).foregroundStyle(SlexInk.secondary)
                    .padding(.leading, inset + metrics.glyphSize + metrics.rowGap)
                    .padding(.bottom, 12)
            }
        }
        .slexRowSurface(open ? tint.opacity(0.09) : .clear)
        .slexRevealOnExpansion(open)
    }
}

private struct Controls: View {
    @State private var quality = 1
    @State private var saved: Int? = 0
    @State private var selected = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Профиль экспорта").font(SlexType.title)
            GlassSegments("Качество", choices: [(0, "720p"), (1, "1080p"), (2, "4K")], selection: $quality)
            VStack(spacing: 4) {
                ForEach(0..<3) { index in
                    Button { selected = index } label: {
                        Label(["Фильм", "Интервью", "Трейлер"][index], systemImage: "film")
                            .padding(.horizontal).frame(maxWidth: .infinity, minHeight: 40, alignment: .leading)
                            .contentShape(Rectangle())
                    }.buttonStyle(SlexActionStyle(.row))
                }
            }
            .background(alignment: .top) {
                SlexListSelection(index: selected, rowHeight: 40, spacing: 4)
            }
            HStack {
                Button(role: .destructive) { saved = nil } label: { Label("Удалить", systemImage: "trash") }
                    .buttonStyle(SlexActionStyle(.destructive)).disabled(saved == nil)
                Spacer()
                Button { saved = quality } label: { Label("Сохранить", systemImage: "checkmark") }
                    .buttonStyle(SlexActionStyle(.prominent)).disabled(saved == quality)
            }
            Spacer()
        }
    }
}
