import SwiftUI

struct ActivityPanel: View {
    @ObservedObject private var store = IslandStore.shared
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss
    private var island: Island { store.island }
    private var ink: Color { colorScheme == .dark ? .white : Color(white: 0.12) }

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 2) {
                tab(.focus, "专注", "timer")
                tab(.fishing, "钓鱼", "fish")
                tab(.ride, "兜风", "bicycle")
            }
            .padding(3).background(ink.opacity(0.07), in: RoundedRectangle(cornerRadius: 9))
            if island.mode == .focus {
                PomodoroView(ink: ink)
            } else {
                ActivityArt().frame(height: 144)
                controls
            }
            Divider()
            HStack {
                Button { openIsland(.decorate) } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "house")
                        Text("我的小岛").fontWeight(.semibold)
                        Image(systemName: "chevron.right").font(.caption2)
                    }.foregroundStyle(ink).frame(height: 24).contentShape(Rectangle())
                }.buttonStyle(.plain)
                Spacer()
                if island.mode != .focus {
                    if let trip = island.trip, !trip.finished {
                        duration(trip.minutes).foregroundStyle(.secondary)
                    } else {
                        Picker("休息时长", selection: $store.island.minutes) {
                            ForEach([5, 15, 0], id: \.self) { minutes in duration(minutes).tag(minutes) }
                        }.labelsHidden().fixedSize().controlSize(.small)
                    }
                } else {
                    Button { openIsland(.weather) } label: {
                        WeatherLabel(compact: true)
                    }.buttonStyle(.plain).foregroundStyle(.secondary).help("天气")
                }
            }
        }.font(.system(size: 12))
    }

    private func openIsland(_ tab: IslandWindows.Tab) {
        dismiss()
        IslandWindows.shared.open(tab)
    }

    private func duration(_ minutes: Int) -> Text {
        minutes == 0 ? Text("不限时") : Text("休息 \(minutes) 分钟")
    }

    private func tab(_ mode: PanelMode, _ title: LocalizedStringKey, _ symbol: String) -> some View {
        let selected = island.mode == mode
        return Button { store.select(mode) } label: {
            HStack(spacing: 4) {
                Image(systemName: symbol)
                Text(title).lineLimit(1).minimumScaleFactor(0.8)
            }
            .fontWeight(selected ? .semibold : .regular)
            .foregroundStyle(ink)
            .frame(maxWidth: .infinity, minHeight: 26)
            .background {
                if selected {
                    RoundedRectangle(cornerRadius: 6).fill(Color(nsColor: .controlBackgroundColor))
                        .shadow(color: .black.opacity(0.14), radius: 2, y: 1)
                }
            }.contentShape(Rectangle())
        }.buttonStyle(.plain).accessibilityAddTraits(selected ? .isSelected : [])
    }

    private var controls: some View {
        let fishing = island.mode == .fishing
        let biting = island.trip?.biting(at: store.now) == true
        return HStack(spacing: 6) {
            VStack(alignment: .leading, spacing: 3) {
                if let trip = island.trip {
                    if trip.finished {
                        Text(trip.catchOfDay?.name ?? "收到明信片").fontWeight(.semibold)
                        Text(fishing ? "鱼已游进池塘" : trip.route?.name ?? "明信片").font(.caption).foregroundStyle(.secondary)
                    } else {
                        Text(!trip.running ? "已暂停" : biting ? "鱼咬钩了！" : trip.route?.name ?? "等鱼上钩…").fontWeight(.semibold)
                        if trip.minutes == 0 {
                            Text("本轮收获 \(trip.collected) 次").font(.caption).foregroundStyle(.secondary)
                        } else {
                            Text(fishing ? "到时自动收竿" : "到站寄回明信片").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                } else {
                    Text(fishing ? "薄荷湖畔" : "选条路线").fontWeight(.semibold)
                    Text(fishing ? "到时自动收竿" : "到站寄回明信片").font(.caption).foregroundStyle(.secondary)
                }
            }.lineLimit(2).minimumScaleFactor(0.85)
            Spacer(minLength: 0)
            if let trip = island.trip {
                if trip.finished {
                    pill("再来", primary: false, action: store.end)
                    pill(fishing ? "看鱼塘" : "看明信片") { openIsland(fishing ? .pond : .cards) }
                } else {
                    pill("结束", primary: false, action: store.end)
                    if biting { pill("收竿") { store.tick(reel: true) } }
                    else { pill(trip.running ? "暂停" : "继续", action: store.togglePause) }
                }
            } else if fishing {
                pill("抛竿") { store.start() }
            } else {
                pill("去山里", primary: false) { store.start(route: .forest) }
                pill("去海边") { store.start(route: .coast) }
            }
        }.frame(minHeight: 36)
    }

    private func pill(_ title: LocalizedStringKey, primary: Bool = true, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).fontWeight(.semibold).lineLimit(1).minimumScaleFactor(0.85)
                .padding(.horizontal, 11).frame(height: 32)
                .foregroundStyle(primary ? Color.white : Color.primary)
                .background(primary ? Color(red: 0.83, green: 0.24, blue: 0.19) : Color.secondary.opacity(0.12), in: Capsule())
        }.buttonStyle(.plain).layoutPriority(1)
    }
}

struct ActivityArt: View {
    @ObservedObject private var store = IslandStore.shared
    @ObservedObject private var weather = WeatherStore.shared
    @ObservedObject private var windows = IslandWindows.shared
    @AppStorage(AppLanguage.key) private var language = AppLanguage.system

    private var subject: IllustratedScene.Subject {
        let trip = store.island.trip
        switch store.island.mode {
        case .focus: return .home(store.island)
        case .fishing: return .lake(biting: trip?.biting(at: store.now) == true, catchOfDay: trip?.finished == true ? trip?.catchOfDay : nil)
        case .ride: return .road(trip?.route ?? .coast, rider: trip?.finished != true)
        }
    }

    var body: some View {
        TimelineView(.everyMinute) { context in
            let trip = store.island.trip
            IllustratedScene(subject: subject, sky: weather.sky(at: context.date),
                             animated: trip?.running ?? (store.island.mode != .ride))
        }
        .clipShape(RoundedRectangle(cornerRadius: 10))
        .overlay(alignment: .top) {
            HStack {
                if let trip = store.island.trip, !trip.finished {
                    Text(trip.time(at: store.now)).monospacedDigit().fontWeight(.semibold)
                        .padding(.horizontal, 8).frame(height: 22).background(.black.opacity(0.55), in: Capsule())
                }
                Spacer()
                let title: LocalizedStringKey = windows.pinned ? "取消置顶" : "置顶为桌宠"
                Button(action: windows.togglePin) {
                    Image(systemName: windows.pinned ? "pin.slash.fill" : "pin")
                        .frame(width: 26, height: 26).background(.black.opacity(0.48), in: Circle())
                }.buttonStyle(.plain).help(title).accessibilityLabel(title)
            }.padding(7).foregroundStyle(.white).font(.system(size: 12))
        }.environment(\.locale, language.locale)
    }
}
