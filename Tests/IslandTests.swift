import XCTest
@testable import SwitchPanel

final class IslandTests: XCTestCase {
    private let start = Date(timeIntervalSince1970: 1797307200) // 04:00 UTC
    private let tokyo = TimeZone(identifier: "Asia/Tokyo")!
    private var sky: IslandSky { IslandSky(at: start, weather: nil, timeZone: tokyo) }

    func testFishCanBeReeledOnlyInLastThirtySecondsAndNeverTwice() throws {
        var island = Island(mode: .fishing)
        island.trips[.fishing] = Outing(minutes: 5, route: nil, at: start)
        island.collect(at: start.addingTimeInterval(269.9), sky: sky, reel: true)
        XCTAssertTrue(island.fish.isEmpty)
        island.collect(at: start.addingTimeInterval(270), sky: sky, reel: true)
        let caught = try XCTUnwrap(island.trip?.catchOfDay)
        XCTAssertTrue(try XCTUnwrap(island.trip).finished)
        island.collect(at: start.addingTimeInterval(300), sky: sky)
        XCTAssertEqual(island.fish, [caught: 1])
    }

    func testPausedDriveSurvivesRelaunchAndSavesTheArrivalSky() throws {
        var island = Island(mode: .ride)
        island.trips[.ride] = Outing(minutes: 15, route: .forest, at: start)
        island.trips[.ride]?.pause(at: start.addingTimeInterval(100.5))
        island = try JSONDecoder().decode(Island.self, from: JSONEncoder().encode(island))
        let later = start.addingTimeInterval(3500)
        XCTAssertEqual(island.trip?.time(at: later), "13:20")
        island.collect(at: later, sky: sky)
        island.trips[.ride]?.started = later
        island.collect(at: later.addingTimeInterval(799.4), sky: sky, reel: true)
        XCTAssertTrue(island.postcards.isEmpty)
        island.collect(at: later.addingTimeInterval(799.5), sky: sky)
        island = try JSONDecoder().decode(Island.self, from: JSONEncoder().encode(island))
        island.collect(at: later.addingTimeInterval(900), sky: sky)
        XCTAssertEqual(island.postcards[.forest]?.visits, 1)
        XCTAssertEqual(island.postcards[.forest]?.sky.timeZone, tokyo)
        XCTAssertNil(island.postcards[.coast])
    }

    func testUnlimitedFishingDoesNotDoubleCollectOrBackfillSleep() {
        var island = Island(mode: .fishing)
        island.trips[.fishing] = Outing(minutes: 0, route: nil, at: start)
        island.collect(at: start.addingTimeInterval(275), sky: sky, reel: true)
        island.collect(at: start.addingTimeInterval(300), sky: sky)
        XCTAssertEqual(island.trip?.collected, 1)
        island.collect(at: start.addingTimeInterval(600), sky: sky)
        XCTAssertEqual(island.trip?.collected, 2)
        island.collect(at: start.addingTimeInterval(86401), sky: sky)
        island.collect(at: start.addingTimeInterval(86402), sky: sky)
        XCTAssertEqual(island.trip?.collected, 3)
        XCTAssertEqual(island.trip?.running, true)
        XCTAssertEqual(island.fish.values.reduce(0, +), 3)
    }

    func testDecorationsChargeOnceAndNeverOverdraw() {
        var island = Island()
        island.toggle(.wheel, harvest: 3)
        island.toggle(.cat, harvest: 3)
        XCTAssertEqual(island.placed, [.wheel])
        island.toggle(.wheel, harvest: 3)
        XCTAssertTrue(island.placed.isEmpty)
        island.toggle(.wheel, harvest: 3)
        XCTAssertEqual(island.placed, [.wheel])
        XCTAssertEqual(island.balance(harvest: 3), 1)
    }

    func testLocalTimeWithoutWeatherAndRealSunsetWithWeather() {
        XCTAssertEqual(sky.daylight, 1)
        XCTAssertNil(sky.condition)
        let ny = TimeZone(identifier: "America/New_York")!
        XCTAssertEqual(IslandSky(at: start, weather: nil, timeZone: ny).daylight, 0)
        let sample = LocalWeather(date: start, timeZone: tokyo, temperature: 3, code: 61, windSpeed: 48,
                                  isDay: true, sunrise: start.addingTimeInterval(-18000), sunset: start.addingTimeInterval(600))
        let sunset = IslandSky(at: start.addingTimeInterval(600), weather: sample, timeZone: tokyo)
        XCTAssertEqual(sunset.daylight, 0.5)
        XCTAssertEqual(sunset.twilight, 1)
        XCTAssertFalse(sunset.morning)
        XCTAssertEqual(sunset.condition, .rain)
        XCTAssertTrue(sunset.windy)
        XCTAssertNil(IslandSky(at: start.addingTimeInterval(1800), weather: sample, timeZone: tokyo).condition)
    }
}
