import SwiftUI

@MainActor
final class IslandWindows: NSObject, ObservableObject, NSWindowDelegate {
    static let shared = IslandWindows()
    enum Tab { case decorate, pond, cards, weather }
    @Published var tab = Tab.decorate
    @Published private(set) var pinned = false
    private var window: NSWindow?
    private var pet: NSPanel?

    func open(_ tab: Tab) {
        self.tab = tab
        DispatchQueue.main.async {
            if self.window == nil {
                let window = NSWindow(contentViewController: NSHostingController(rootView: IslandView()))
                window.styleMask = [.closable, .titled]
                window.isReleasedWhenClosed = false
                window.delegate = self
                window.center()
                self.window = window
            }
            NSApp.activate(ignoringOtherApps: true)
            self.window?.makeKeyAndOrderFront(nil)
        }
    }

    func windowWillClose(_ notification: Notification) {
        window = nil
    }

    func togglePin() {
        if let pet {
            pet.orderOut(nil)
            self.pet = nil
            pinned = false
            return
        }
        let panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 224, height: 126),
                            styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .floating
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isMovableByWindowBackground = true
        panel.hidesOnDeactivate = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.contentView = NSHostingView(rootView: ActivityArt())
        if !panel.setFrameAutosaveName("SwitchPanelPet") || !panel.setFrameUsingName("SwitchPanelPet") {
            panel.center()
        }
        pet = panel
        pinned = true
        panel.orderFrontRegardless()
    }
}

private extension IslandItem {
    var name: LocalizedStringKey {
        switch self {
        case .flowers: return "向日葵花圃"
        case .wheel: return "彩色风车"
        case .cat: return "橘猫的小窝"
        }
    }
    var detail: LocalizedStringKey {
        switch self {
        case .flowers: return "在栅栏旁种一排向日葵。"
        case .wheel: return "有风时，风车转得更快。"
        case .cat: return "请橘猫来岛上晒太阳。"
        }
    }
}

struct IslandView: View {
    @AppStorage(AppLanguage.key) private var language = AppLanguage.system
    @ObservedObject private var store = IslandStore.shared
    @ObservedObject private var clock = PomodoroClock.shared
    @ObservedObject private var weather = WeatherStore.shared
    @ObservedObject private var windows = IslandWindows.shared
    @State private var preview: Route?
    private var island: Island { store.island }
    private var balance: Int { island.balance(harvest: clock.session.history.count) }
    private let accent = Color(red: 0.85, green: 0.25, blue: 0.19)

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("番茄小岛").font(.headline)
                Spacer()
                Image.pixelArt("Tomato").accessibilityLabel("番茄")
                Text(balance, format: .number).fontWeight(.semibold)
            }.padding(.horizontal, 16).frame(height: 34)
            TimelineView(.everyMinute) { context in
                if let route = preview, let card = island.postcards[route] {
                    PixelScene(subject: .road(route, rider: false), sky: card.sky, animated: false)
                        .overlay(alignment: .bottomLeading) {
                            HStack {
                                Text(route.name)
                                Text(card.sky.period)
                                if let condition = card.sky.condition { Text(condition.name) }
                                Text(card.date, style: .date).environment(\.timeZone, card.sky.timeZone)
                            }.badgeStyle()
                        }
                } else {
                    PixelScene(subject: .home(island), sky: weather.sky(at: context.date))
                        .overlay(alignment: .bottomLeading) {
                            Button { windows.tab = .weather } label: { WeatherLabel().badgeStyle() }.buttonStyle(.plain)
                        }
                }
            }.frame(height: 224)
            HStack(spacing: 14) {
                tab(.decorate, "布置")
                tab(.pond, "鱼塘", count: island.fish.values.reduce(0, +))
                tab(.cards, "明信片", count: island.postcards.values.reduce(0) { $0 + $1.visits })
                Spacer(minLength: 0)
                tab(.weather, "天气")
            }.padding(.horizontal, 14)
            Divider()
            Group {
                switch windows.tab {
                case .decorate: decorations
                case .pond: pond
                case .cards: cards
                case .weather: WeatherView()
                }
            }.padding(.horizontal, 14).padding(.vertical, 10)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
        .frame(width: 416, height: 502)
        .onChange(of: windows.tab) { _ in preview = nil }
        .environment(\.locale, language.locale)
    }

    private func tab(_ tab: IslandWindows.Tab, _ name: LocalizedStringKey, count: Int? = nil) -> some View {
        let selected = windows.tab == tab
        return Button { windows.tab = tab; preview = nil } label: {
            HStack(spacing: 4) {
                Text(name)
                if let count { Text(verbatim: "· \(count)") }
            }
            .fontWeight(.semibold).foregroundStyle(selected ? .primary : .secondary)
            .lineLimit(1).minimumScaleFactor(0.82).frame(height: 36)
            .overlay(alignment: .bottom) { if selected { accent.frame(height: 2) } }
            .contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var decorations: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(IslandItem.allCases, id: \.self) { item in
                let owned = island.owned.contains(item)
                HStack(spacing: 10) {
                    Image.pixelArt(item.image).resizable().interpolation(.none).scaledToFit().frame(width: 36, height: 32)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(item.name).fontWeight(.semibold)
                        Text(item.detail).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                    Button {
                        store.island.toggle(item, harvest: clock.session.history.count)
                    } label: {
                        HStack(spacing: 4) {
                            if owned {
                                Text(island.placed.contains(item) ? "收起" : "摆放")
                            } else {
                                Text("兑换")
                                Text(item.rawValue, format: .number)
                                Image.pixelArt("Tomato").accessibilityLabel("番茄")
                            }
                        }.font(.system(size: 12, weight: .medium)).padding(.horizontal, 10)
                            .frame(height: 28).background(.secondary.opacity(0.12), in: Capsule())
                    }.buttonStyle(.plain).disabled(!owned && balance < item.rawValue)
                }.frame(minHeight: 36)
                Divider()
            }
            Text("每轮专注收获一颗番茄，兑换不影响专注记录。").font(.caption).foregroundStyle(.secondary)
        }
    }

    private var pond: some View {
        VStack(alignment: .leading, spacing: 12) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 10) {
                ForEach(PondFish.allCases, id: \.self) { fish in
                    let count = island.fish[fish] ?? 0
                    HStack {
                        Image.pixelArt("PondFish\(fish.rawValue)").resizable().interpolation(.none).scaledToFit()
                            .frame(width: 32, height: 28).grayscale(count == 0 ? 1 : 0)
                        Text(fish.name).font(.system(size: 12, weight: .medium))
                        Spacer(minLength: 0)
                        Text("×\(count)").monospacedDigit()
                    }.opacity(count == 0 ? 0.5 : 1).padding(.horizontal, 4)
                }
            }
            Divider()
            Text("钓到的鱼会住在这里，不用喂食。").font(.caption).foregroundStyle(.secondary)
        }
    }

    private var cards: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                ForEach(Route.allCases, id: \.self) { route in
                    let card = island.postcards[route]
                    Button { preview = preview == route ? nil : route } label: {
                        VStack {
                            PixelScene(subject: .road(route, rider: false), sky: card?.sky ?? weather.sky(at: Date()), animated: false)
                                .frame(height: 100).grayscale(card == nil ? 1 : 0)
                            HStack {
                                Text(route.name)
                                if let card { Text("×\(card.visits)") } else { Text("未到访") }
                            }.font(.caption)
                        }.padding(6).background(.background, in: RoundedRectangle(cornerRadius: 7))
                            .overlay { if preview == route { RoundedRectangle(cornerRadius: 7).stroke(accent, lineWidth: 2) } }
                    }.buttonStyle(.plain).disabled(card == nil)
                }
            }
            Text("兜风结束后，沿途的风景会寄回这里。").font(.caption).foregroundStyle(.secondary)
        }
    }
}

private extension View {
    func badgeStyle() -> some View {
        self.font(.system(size: 12, weight: .medium)).foregroundStyle(.white)
            .padding(.horizontal, 9).padding(.vertical, 6)
            .background(.black.opacity(0.56), in: RoundedRectangle(cornerRadius: 7)).padding(10)
    }
}
