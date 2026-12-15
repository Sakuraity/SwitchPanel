import XCTest
import Combine
@testable import SwitchPanel

final class WeatherTests: XCTestCase {
    private let tokyo = WeatherCity(name: "Tokyo", displayName: "Tokyo, Japan", latitude: 35.7,
                                    longitude: 139.7, timezone: "Asia/Tokyo")

    func testForecastOnlySendsTenthsOfDegrees() throws {
        let url = OpenMeteo.forecastURL(latitude: 35.68952, longitude: -122.4194)
        let query = try XCTUnwrap(URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems)
        XCTAssertEqual(query.first { $0.name == "latitude" }?.value, "35.7")
        XCTAssertEqual(query.first { $0.name == "longitude" }?.value, "-122.4")
        XCTAssertEqual(query.first { $0.name == "timeformat" }?.value, "unixtime")
    }

    func testCityResultsDistinguishNamesakesAndAllowMissingMetadata() throws {
        let json = """
        {"results":[
          {"name":"Tokyo","admin1":"Tokyo","country":"Japan","latitude":35.6895,"longitude":139.69171,"timezone":"Asia/Tokyo"},
          {"name":"Tokyo","latitude":-8.4,"longitude":147.15}
        ]}
        """
        let cities = try WeatherCity.cities(from: Data(json.utf8))
        XCTAssertEqual(cities.first, tokyo)
        XCTAssertEqual(cities.last?.displayName, "Tokyo")
        XCTAssertNil(cities.last?.timezone)
        XCTAssertNotEqual(cities.first?.id, cities.last?.id)
        XCTAssertTrue(try WeatherCity.cities(from: Data("{}".utf8)).isEmpty)
    }

    func testSunEventsUseLocationDayWithoutShiftingUnixTime() throws {
        let json = """
        {"timezone":"Asia/Tokyo",
         "current":{"time":1797307200,"temperature_2m":8.4,"weather_code":1,"is_day":1,"wind_speed_10m":6.1},
         "daily":{"sunrise":[1797284594,1797371035],"sunset":[1797319738,1797406158]}}
        """
        let weather = try LocalWeather.decode(Data(json.utf8))
        XCTAssertEqual(weather.timeZone.identifier, "Asia/Tokyo")
        XCTAssertEqual(weather.date.timeIntervalSince1970, 1797307200)
        XCTAssertEqual(weather.sunrise?.timeIntervalSince1970, 1797284594) // Previous UTC date.
        XCTAssertEqual(weather.sunset?.timeIntervalSince1970, 1797319738)
        XCTAssertEqual(weather.temperature, 8.4)
        XCTAssertEqual(weather.windSpeed, 6.1)
        XCTAssertEqual(weather.code, 1)
        XCTAssertTrue(weather.isDay)
    }

    func testMissingOrPolarEventsDoNotBorrowTomorrow() throws {
        for event in ["null", "1797260400"] {
            let json = """
            {"timezone":"Asia/Tokyo",
             "current":{"time":1797307200,"temperature_2m":-3,"weather_code":3,"is_day":0,"wind_speed_10m":0},
             "daily":{"sunrise":[\(event),1797371035],"sunset":[\(event),1797406158]}}
            """
            let weather = try LocalWeather.decode(Data(json.utf8))
            XCTAssertNil(weather.sunrise)
            XCTAssertNil(weather.sunset)
            XCTAssertFalse(weather.isDay)
        }
    }

    func testFreshnessExpiresAtThirtyMinutesOrLocalMidnight() throws {
        let zone = try XCTUnwrap(TimeZone(identifier: "Asia/Tokyo"))
        func sample(_ time: TimeInterval) -> LocalWeather {
            LocalWeather(date: Date(timeIntervalSince1970: time), timeZone: zone, temperature: 10,
                         code: 0, windSpeed: 0, isDay: false, sunrise: nil, sunset: nil)
        }
        let noon = sample(1797303600)
        XCTAssertTrue(noon.isCurrent(at: noon.date.addingTimeInterval(900)))
        XCTAssertFalse(noon.isCurrent(at: noon.date.addingTimeInterval(1800)))
        XCTAssertFalse(noon.isCurrent(at: noon.date.addingTimeInterval(-900)))
        let midnight = Date(timeIntervalSince1970: 1797346800)
        XCTAssertFalse(sample(1797345900).isCurrent(at: midnight))
    }

    @MainActor
    func testManualSelectionRestoresButWeatherDoesNotAndDisableClearsSelection() async {
        let suite = "WeatherTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = WeatherStore(defaults: defaults) { _ in
            let json = """
            {"timezone":"Asia/Tokyo","current":{"time":\(Date().timeIntervalSince1970),
             "temperature_2m":10,"weather_code":1,"is_day":1,"wind_speed_10m":0}}
            """
            return Data(json.utf8)
        }
        XCTAssertFalse(store.enabled)
        XCTAssertFalse(store.loading)
        store.select(tokyo)
        await waitForResult(store)
        XCTAssertEqual(store.weather?.temperature, 10)
        XCTAssertFalse(store.automatic)
        XCTAssertFalse(store.failed)

        let restored = WeatherStore(defaults: defaults) { _ in throw URLError(.notConnectedToInternet) }
        XCTAssertEqual(restored.city, tokyo)
        XCTAssertTrue(restored.loading)
        XCTAssertNil(restored.weather)
        await waitForResult(restored)
        XCTAssertTrue(restored.failed)
        XCTAssertFalse(restored.locationDenied)
        restored.disable()
        XCTAssertFalse(restored.failed)
        XCTAssertFalse(WeatherStore(defaults: defaults).enabled)
    }

    @MainActor
    func testSwitchingCitiesCancelsPreviousRequestAndIgnoresItsResult() async {
        let suite = "WeatherTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let started = expectation(description: "Tokyo started")
        let cancelled = expectation(description: "Tokyo cancelled")
        let tokyoURL = OpenMeteo.forecastURL(latitude: tokyo.latitude, longitude: tokyo.longitude, timezone: tokyo.timezone)
        let store = WeatherStore(defaults: defaults) { url in
            if url == tokyoURL {
                started.fulfill()
                do { try await Task.sleep(nanoseconds: 5_000_000_000) }
                catch is CancellationError { cancelled.fulfill() }
                throw URLError(.networkConnectionLost)
            }
            let json = """
            {"timezone":"Europe/Paris","current":{"time":\(Date().timeIntervalSince1970),
             "temperature_2m":12,"weather_code":2,"is_day":1,"wind_speed_10m":8}}
            """
            return Data(json.utf8)
        }
        store.select(tokyo)
        await fulfillment(of: [started], timeout: 2)
        store.select(WeatherCity(name: "Paris", displayName: "Paris", latitude: 48.9,
                                 longitude: 2.4, timezone: "Europe/Paris"))
        await fulfillment(of: [cancelled], timeout: 2)
        await waitForResult(store)
        XCTAssertEqual(store.weather?.timeZone.identifier, "Europe/Paris")
        XCTAssertFalse(store.failed)
    }

    @MainActor
    private func waitForResult(_ store: WeatherStore) async {
        let done = expectation(description: "Weather request finished")
        let token = store.$loading.sink { if !$0 { done.fulfill() } }
        await fulfillment(of: [done], timeout: 2)
        token.cancel()
    }
}
