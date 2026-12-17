import SwiftUI

extension Image {
    static func art(_ name: String) -> Image {
        guard let image = NSImage(named: name) else { return Image(systemName: "timer") }
        return Image(nsImage: image)
    }

    static func fruit(golden: Bool = false) -> some View {
        Image.art(golden ? "Honey" : "Berry").resizable().scaledToFit().frame(width: 16, height: 16)
            .accessibilityLabel(golden ? Text("金番茄") : Text("番茄"))
    }
}

extension Pomodoro {
    func illustration(in sky: IslandSky) -> String {
        if paused { return "TimerSleep" }
        switch phase {
        case .idle: return "TimerSleep"
        case .rest: return "TimerTea"
        case .harvest: return "TimerHarvest"
        case .focus: return "Timer" + sky.illustration
        }
    }
}

struct PomodoroView: View {
    let ink: Color
    @ObservedObject private var clock = PomodoroClock.shared
    @ObservedObject private var weather = WeatherStore.shared
    private var session: Pomodoro { clock.session }
    private let tomato = Color(red: 0.83, green: 0.24, blue: 0.19)

    private var title: LocalizedStringKey {
        if session.paused { return "已暂停" }
        switch session.phase {
        case .idle: return "番茄钟"
        case .focus: return "专注中"
        case .rest: return "休息中"
        case .harvest: return session.history.last?.golden == true ? "收获金番茄！" : "收获一颗番茄！"
        }
    }

    var body: some View {
        let fruits = session.fruits(on: clock.now)
        let today = Text("今日收获  \(fruits.reduce(0) { $0 + $1.minutes }) 分钟")
        VStack(spacing: 10) {
            IllustratedScene(subject: .timer(session), sky: weather.sky(at: clock.now),
                             animated: !session.paused && (session.phase == .focus || session.phase == .harvest))
            .frame(height: 104)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay(alignment: .topLeading) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(.system(size: 12, weight: .semibold))
                    if session.phase == .harvest, let fruit = session.history.last {
                        Text("\(fruit.minutes) 分钟").font(.system(size: 26, weight: .semibold))
                        if Calendar.current.isDate(fruit.date, inSameDayAs: clock.now) {
                            today.font(.system(size: 11))
                        } else {
                            Text(fruit.date, format: .dateTime.month().day().hour().minute()).font(.system(size: 11))
                        }
                    } else {
                        Text(clock.time).font(.system(size: 34, weight: .semibold)).monospacedDigit()
                        let progress = session.phase == .idle ? 0 : 1 - Double(session.remaining(at: clock.now)) / Double(session.duration)
                        Capsule().fill(.white.opacity(0.22)).frame(width: 88, height: 4)
                            .overlay(alignment: .leading) {
                                Capsule().fill(Color(red: 1, green: 0.74, blue: 0.31)).frame(width: 88 * max(0, progress))
                            }
                    }
                }
                .lineLimit(1).minimumScaleFactor(0.78).frame(width: 110, alignment: .leading)
                .foregroundStyle(Color(red: 1, green: 0.96, blue: 0.87)).padding(13)
            }
            HStack(spacing: 8) {
                if session.phase == .harvest {
                    Button(action: clock.stop) {
                        HStack(spacing: 4) {
                            Image(systemName: "checkmark").fontWeight(.semibold)
                            Text("结束本轮")
                        }
                        .foregroundStyle(ink).padding(.horizontal, 6).frame(height: 32)
                        .contentShape(Rectangle())
                    }
                    Spacer(minLength: 0)
                    Button(action: clock.startNextRound) {
                        Text("再来一轮").padding(.horizontal, 8).frame(height: 32)
                            .foregroundStyle(ink).background(ink.opacity(0.08), in: Capsule())
                    }
                    Button(action: clock.primary) {
                        Text("休息 \(session.breakMinutes) 分钟").padding(.horizontal, 8).frame(height: 32)
                            .foregroundStyle(.white).background(tomato, in: Capsule())
                    }
                } else {
                    VStack(alignment: .leading, spacing: 3) {
                        today.font(.system(size: 11)).foregroundStyle(.secondary)
                        HStack(spacing: 2) {
                            if fruits.isEmpty {
                                Text("完成一轮收获一颗").font(.caption).foregroundStyle(.secondary)
                            }
                            ForEach(fruits.indices.suffix(5), id: \.self) { index in
                                Image.fruit(golden: fruits[index].golden)
                            }
                        }.frame(height: 16)
                    }
                    Spacer(minLength: 0)
                    if session.phase != .idle {
                        let rest = session.phase == .rest
                        control(rest ? "跳过" : "结束", symbol: rest ? "forward.end.fill" : "stop.fill", primary: false)
                    }
                    let play = session.phase == .idle || session.paused
                    control(session.phase == .idle ? "开始专注" : play ? "继续" : "暂停", symbol: play ? "play.fill" : "pause.fill", primary: true)
                }
            }
            .frame(minHeight: 36)
            .font(.system(size: 12)).lineLimit(1).minimumScaleFactor(0.85).buttonStyle(.plain)
            if let warning = clock.warning { Text(warning).font(.caption) }
        }
    }

    private func control(_ label: LocalizedStringKey, symbol: String, primary: Bool) -> some View {
        Button(action: primary ? clock.primary : clock.stop) {
            Image(systemName: symbol).font(.system(size: primary ? 15 : 12, weight: .semibold))
                .foregroundStyle(primary ? Color.white : Color.secondary)
                .frame(width: 36, height: 36)
                .background(primary ? tomato : Color.secondary.opacity(0.12), in: Circle())
                .contentShape(Circle())
        }.help(label).accessibilityLabel(label)
    }
}

struct PomodoroSettings: View {
    @ObservedObject private var clock = PomodoroClock.shared

    var body: some View {
        Form {
            Stepper("专注：\(clock.session.focusMinutes) 分钟", value: $clock.session.focusMinutes, in: 1...90)
            Stepper("短休息：\(clock.session.shortBreak) 分钟", value: $clock.session.shortBreak, in: 1...30)
            Stepper("每四轮长休息：\(clock.session.longBreak) 分钟", value: $clock.session.longBreak, in: 1...60)
            Toggle("菜单栏显示倒计时", isOn: $clock.session.showTime)
            Toggle("专注时保持唤醒", isOn: $clock.session.keepAwake)
            Toggle("专注时隐藏桌面图标（会重启访达）", isOn: $clock.session.hideIcons)
            Text("时长从下一轮起生效。暂停或结束时恢复系统状态。")
                .font(.caption).foregroundStyle(.secondary)
        }.padding()
    }
}

struct HarvestHistory: View {
    @ObservedObject private var clock = PomodoroClock.shared

    var body: some View {
        if clock.session.history.isEmpty {
            Text("完成一次专注，就能收获第一颗番茄。").foregroundStyle(.secondary)
        } else {
            List(clock.session.history.reversed(), id: \.date) { fruit in
                HStack {
                    Image.fruit(golden: fruit.golden)
                    Text(fruit.date, format: .dateTime.year().month().day().hour().minute())
                    Spacer()
                    Text("\(fruit.minutes) 分钟")
                }
            }
        }
    }
}
