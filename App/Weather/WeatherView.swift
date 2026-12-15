import SwiftUI

struct WeatherLabel: View {
    @ObservedObject private var store = WeatherStore.shared
    var compact = false

    var body: some View {
        TimelineView(.everyMinute) { context in
            let sky = store.sky(at: context.date)
            HStack(spacing: 5) {
                if !compact {
                    if let city = store.city { Text(city.name).truncationMode(.tail) }
                    else { Text(store.automatic && store.weather != nil ? "当前位置" : "本地时间") }
                }
                Text(context.date, style: .time).monospacedDigit().fixedSize()
                if let weather = store.weather, let condition = sky.condition {
                    Text(condition.name)
                    Text(verbatim: "\(Int(weather.temperature.rounded()))°C")
                } else if !compact {
                    Text(sky.period)
                } else {
                    Image(systemName: "cloud.sun")
                }
            }.lineLimit(1).environment(\.timeZone, store.sceneZone)
        }
    }
}

struct WeatherView: View {
    @ObservedObject private var store = WeatherStore.shared
    @Environment(\.locale) private var locale
    @State private var query = ""
    @State private var search: Task<Void, Never>?
    @State private var results = [WeatherCity]()
    @State private var message: LocalizedStringKey?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Button(action: store.useLocation) {
                    Label("使用当前位置", systemImage: "location")
                }
                Spacer()
                if store.enabled {
                    Button("刷新", action: store.refresh).disabled(store.loading)
                    Button("关闭同步", action: store.disable)
                }
            }
            HStack {
                TextField("搜索城市", text: $query).onSubmit(findCities)
                    .onChange(of: query) { _ in clearSearch() }
                Button("搜索", action: findCities).disabled(query.isEmpty || search != nil)
            }
            if search != nil {
                ProgressView().controlSize(.small)
            } else if let message {
                Text(message).foregroundStyle(.secondary)
            } else if !results.isEmpty {
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(results) { city in
                            Button {
                                store.select(city)
                                query = ""
                                clearSearch()
                            } label: {
                                Text(city.displayName).frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.vertical, 5).contentShape(Rectangle())
                            }.buttonStyle(.link)
                        }
                    }
                }
            } else {
                status
                Text("默认跟随 Mac 时间。启用后，城市名或粗略坐标将发送给 Open-Meteo，用于查询天气和日出日落。")
                    .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            HStack {
                Link("Open-Meteo", destination: URL(string: "https://open-meteo.com/")!)
                Text("·")
                Link("GeoNames", destination: URL(string: "https://www.geonames.org/")!)
            }.font(.caption)
        }.onDisappear(perform: clearSearch)
    }

    @ViewBuilder private var status: some View {
        if store.locationDenied {
            Text("定位未授权，请在系统设置中允许定位或选择城市。")
        } else if store.loading {
            Text("正在更新…")
        } else if store.failed {
            Text("暂时无法获取天气")
        } else if let weather = store.weather {
            HStack(spacing: 5) {
                if let rise = weather.sunrise, let set = weather.sunset {
                    Text("日出"); Text(rise, style: .time)
                    Spacer(); Text("日落"); Text(set, style: .time)
                    Spacer()
                }
                Text("更新于"); Text(weather.date, style: .time)
            }.environment(\.timeZone, weather.timeZone).font(.caption).monospacedDigit()
        }
    }

    private func clearSearch() {
        search?.cancel()
        search = nil
        results = []
        message = nil
    }

    private func findCities() {
        clearSearch()
        guard !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        search = Task {
            let cities = try? await WeatherCity.search(query, language: locale.identifier)
            guard !Task.isCancelled else { return }
            search = nil
            results = cities ?? []
            if results.isEmpty { message = cities == nil ? "搜索失败，请重试。" : "未找到城市" }
        }
    }
}
