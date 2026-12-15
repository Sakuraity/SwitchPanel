import Foundation

struct WeatherCity: Identifiable, Codable, Equatable {
    let name: String
    let displayName: String
    let latitude: Double
    let longitude: Double
    let timezone: String?

    var id: String { "\(displayName):\(latitude):\(longitude)" }

    init(name: String, displayName: String, latitude: Double, longitude: Double, timezone: String?) {
        self.name = name
        self.displayName = displayName
        self.latitude = OpenMeteo.coarse(latitude)
        self.longitude = OpenMeteo.coarse(longitude)
        self.timezone = timezone
    }

    static func search(_ query: String, language: String) async throws -> [WeatherCity] {
        let name = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return [] }
        let locale = language == "system" ? Locale.current : Locale(identifier: language)
        var url = URLComponents(string: "https://geocoding-api.open-meteo.com/v1/search")!
        url.queryItems = [
            URLQueryItem(name: "name", value: name),
            URLQueryItem(name: "language", value: locale.language.languageCode?.identifier ?? "en"),
            URLQueryItem(name: "count", value: "10"),
        ]
        return try await cities(from: OpenMeteo.data(from: url.url!))
    }

    static func cities(from data: Data) throws -> [WeatherCity] {
        struct Place: Decodable {
            let name: String
            let admin1, country, timezone: String?
            let latitude, longitude: Double
        }
        struct Response: Decodable { let results: [Place]? }

        let places = try JSONDecoder().decode(Response.self, from: data).results ?? []
        var seen = Set<String>()
        return places.map { place in
            var parts = [place.name]
            for part in [place.admin1, place.country].compactMap({ $0 }) where !parts.contains(part) {
                parts.append(part)
            }
            return WeatherCity(name: place.name, displayName: parts.joined(separator: ", "),
                               latitude: place.latitude, longitude: place.longitude, timezone: place.timezone)
        }.filter { seen.insert($0.id).inserted }
    }
}

struct LocalWeather {
    let date: Date
    let timeZone: TimeZone
    let temperature: Double // °C
    let code: Int
    let windSpeed: Double // km/h
    let isDay: Bool
    let sunrise: Date?
    let sunset: Date?

    var expiresAt: Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        // Current conditions are sampled every 15 minutes. Don't reuse yesterday's sun times.
        let limit = date.addingTimeInterval(1800)
        return min(limit, calendar.dateInterval(of: .day, for: date)?.end ?? limit)
    }

    func isCurrent(at now: Date) -> Bool {
        date <= now && now < expiresAt
    }

    static func decode(_ data: Data) throws -> LocalWeather {
        struct Current: Decodable {
            let time: Date
            let temperature_2m, wind_speed_10m: Double
            let weather_code, is_day: Int
        }
        struct Daily: Decodable { let sunrise, sunset: [Date?]? }
        struct Forecast: Decodable {
            let timezone: String
            let current: Current
            let daily: Daily?
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        let forecast = try decoder.decode(Forecast.self, from: data)
        guard let zone = TimeZone(identifier: forecast.timezone) else { throw URLError(.cannotParseResponse) }
        let current = forecast.current
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        func event(_ dates: [Date?]?) -> Date? {
            dates?.compactMap { $0 }.first { calendar.isDate($0, inSameDayAs: current.time) }
        }
        let rise = event(forecast.daily?.sunrise)
        let set = event(forecast.daily?.sunset)
        // In polar night Open-Meteo can return midnight for both events.
        return LocalWeather(date: current.time, timeZone: zone, temperature: current.temperature_2m,
                            code: current.weather_code, windSpeed: current.wind_speed_10m, isDay: current.is_day == 1,
                            sunrise: rise == set ? nil : rise, sunset: rise == set ? nil : set)
    }
}

enum OpenMeteo {
    private static let session = URLSession(configuration: .ephemeral)

    static func coarse(_ coordinate: Double) -> Double {
        (coordinate * 10).rounded() / 10
    }

    static func forecastURL(latitude: Double, longitude: Double, timezone: String? = nil) -> URL {
        var url = URLComponents(string: "https://api.open-meteo.com/v1/forecast")!
        url.queryItems = [
            URLQueryItem(name: "latitude", value: String(coarse(latitude))),
            URLQueryItem(name: "longitude", value: String(coarse(longitude))),
            URLQueryItem(name: "current", value: "temperature_2m,weather_code,is_day,wind_speed_10m"),
            URLQueryItem(name: "daily", value: "sunrise,sunset"),
            URLQueryItem(name: "forecast_days", value: "2"),
            URLQueryItem(name: "timezone", value: timezone ?? "auto"),
            URLQueryItem(name: "timeformat", value: "unixtime"),
        ]
        return url.url!
    }

    static func data(from url: URL) async throws -> Data {
        let request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        let (data, response) = try await session.data(for: request)
        try Task.checkCancellation()
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return data
    }
}
