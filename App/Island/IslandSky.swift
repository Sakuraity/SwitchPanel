import SwiftUI

struct IslandSky: Codable {
    enum Condition: String, Codable {
        case clear, cloudy, overcast, rain, snow, fog, storm, windy

        init?(code: Int, windSpeed: Double) {
            switch code {
            case 0...3 where windSpeed >= 40: self = .windy
            case 0, 1: self = .clear
            case 2: self = .cloudy
            case 3: self = .overcast
            case 45, 48: self = .fog
            case 51...67, 80...82: self = .rain
            case 71...77, 85, 86: self = .snow
            case 95...99: self = .storm
            default: return nil
            }
        }

        var name: LocalizedStringKey {
            switch self {
            case .clear: return "晴"
            case .cloudy: return "多云"
            case .overcast: return "阴"
            case .rain: return "雨"
            case .snow: return "雪"
            case .fog: return "雾"
            case .storm: return "雷雨"
            case .windy: return "大风"
            }
        }
    }

    let timeZone: TimeZone
    let daylight: Double
    let twilight: Double
    let morning: Bool
    let condition: Condition?
    let windy: Bool

    enum Light: String {
        case dawn = "Dawn", day = "Day", dusk = "Dusk", night = "Night"
    }

    var light: Light {
        if twilight > 0.35 { return morning ? .dawn : .dusk }
        return daylight > 0.5 ? .day : .night
    }

    var period: LocalizedStringKey {
        switch light {
        case .dawn: return "清晨"
        case .day: return "白天"
        case .dusk: return "黄昏"
        case .night: return "夜晚"
        }
    }

    var illustration: String {
        switch condition {
        case .rain: return "Rain"
        case .snow: return "Snow"
        case .fog: return "Fog"
        case .storm: return "Storm"
        default: return light.rawValue
        }
    }

    init(at date: Date, weather: LocalWeather?, timeZone: TimeZone) {
        self.timeZone = timeZone
        let sample = weather.flatMap { $0.isCurrent(at: date) ? $0 : nil }
        condition = sample.flatMap { Condition(code: $0.code, windSpeed: $0.windSpeed) }
        windy = (sample?.windSpeed ?? 0) >= 25
        // Signed distance to the closest horizon crossing, positive during the day.
        let distance: Double
        if let sample {
            guard let rise = sample.sunrise, let set = sample.sunset, rise < set else {
                daylight = sample.isDay ? 1 : 0
                twilight = 0
                morning = false
                return
            }
            let afterRise = date.timeIntervalSince(rise), beforeSet = set.timeIntervalSince(date)
            distance = min(afterRise, beforeSet) / 3600
            morning = afterRise < beforeSet
        } else {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = timeZone
            let hour = Double(calendar.component(.hour, from: date)) + Double(calendar.component(.minute, from: date)) / 60
            distance = min(hour - 6, 18 - hour)
            morning = hour < 12
        }
        daylight = min(1, max(0, distance + 0.5))
        twilight = max(0, 1 - abs(distance) / 1.25)
    }
}

extension WeatherStore {
    var sceneZone: TimeZone {
        weather?.timeZone ?? city?.timezone.flatMap(TimeZone.init(identifier:)) ?? .autoupdatingCurrent
    }

    func sky(at date: Date) -> IslandSky {
        IslandSky(at: date, weather: weather, timeZone: sceneZone)
    }
}
