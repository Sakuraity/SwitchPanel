import AppKit
import SwiftUI

struct SettingsView: View {
    @ObservedObject private var store = PreferencesStore.shared
    @AppStorage(AppLanguage.key) private var language = AppLanguage.system

    var body: some View {
        VStack(spacing: 12) {
            tabs
                .padding(.top, 12)
            HStack {
                Label("语言", systemImage: "globe")
                Spacer()
                Picker("语言", selection: $language) {
                    Text("跟随系统").tag(AppLanguage.system)
                    Text(verbatim: "English").tag(AppLanguage.english)
                    Text(verbatim: "简体中文").tag(AppLanguage.simplified)
                    Text(verbatim: "繁體中文").tag(AppLanguage.traditional)
                    Text(verbatim: "日本語").tag(AppLanguage.japanese)
                    Text(verbatim: "한국어").tag(AppLanguage.korean)
                }
                .labelsHidden()
                .frame(width: 170, alignment: .trailing)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 14)
        }
        .frame(width: 420)
        .environment(\.locale, language.locale)
    }

    private var tabs: some View {
        TabView {
            Form {
                Text("拖动调整菜单栏面板中的开关顺序。取消勾选可在面板中隐藏该项（不改变系统状态）。")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                List {
                    ForEach(store.toggleOrder, id: \.self) { id in
                        HStack {
                            Toggle(isOn: Binding(
                                get: { !store.isHidden(id) },
                                set: { store.setHidden(id, hidden: !$0) }
                            )) {
                                Text(id.displayName)
                            }
                        }
                    }
                    .onMove(perform: store.moveToggle)
                }
                .frame(minHeight: 200)
            }
            .padding()
            .tabItem {
                Label {
                    Text("开关")
                } icon: {
                    Image(nsImage: MenuBarIcon.settingsImage)
                }
            }
            PomodoroSettings().tabItem { Label("番茄钟", systemImage: "timer") }
            HarvestHistory().tabItem { Label("收获记录", systemImage: "clock") }
        }
        .frame(width: 420, height: 320)
    }
}
