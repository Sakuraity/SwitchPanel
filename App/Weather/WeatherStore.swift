import Foundation
import Combine
import CoreLocation

@MainActor
final class WeatherStore: NSObject, ObservableObject {
    static let shared = WeatherStore()

    private enum Source: Codable {
        case location
        case city(WeatherCity)
    }

    @Published private var source: Source?
    @Published private var latest: LocalWeather?
    @Published private(set) var loading = false
    @Published private(set) var locationDenied = false
    @Published private(set) var failed = false

    var enabled: Bool { source != nil }
    var automatic: Bool {
        if case .location = source { return true }
        return false
    }
    var city: WeatherCity? {
        if case .city(let city) = source { return city }
        return nil
    }
    var weather: LocalWeather? {
        guard let latest, latest.isCurrent(at: Date()) else { return nil }
        return latest
    }

    private static let key = "weather.source.v1"
    private let defaults: UserDefaults
    private let fetch: (URL) async throws -> Data
    private var manager: CLLocationManager?
    private var authorization: CLAuthorizationStatus = .notDetermined
    private var request: Task<Void, Never>?
    private var nextRefresh: DispatchWorkItem?

    init(defaults: UserDefaults = .standard, fetch: @escaping (URL) async throws -> Data = OpenMeteo.data) {
        self.defaults = defaults
        self.fetch = fetch
        super.init()
        source = defaults.data(forKey: Self.key).flatMap { try? JSONDecoder().decode(Source.self, from: $0) }
        refresh()
    }

    func useLocation() { choose(.location) }
    func select(_ city: WeatherCity) { choose(.city(city)) }
    func disable() { choose(nil) }
    func refresh() { start(allowPrompt: false) }

    private func choose(_ selection: Source?) {
        latest = nil
        source = selection
        // Automatic mode persists only the opt-in, never a location fix.
        defaults.set(selection.flatMap { try? JSONEncoder().encode($0) }, forKey: Self.key)
        start(allowPrompt: automatic)
    }

    private func start(allowPrompt: Bool) {
        nextRefresh?.cancel()
        request?.cancel()
        manager?.delegate = nil
        manager?.stopUpdatingLocation()
        manager = nil
        loading = enabled
        failed = false
        locationDenied = false

        if let city {
            load(latitude: city.latitude, longitude: city.longitude)
        } else if automatic {
            let manager = CLLocationManager()
            self.manager = manager
            authorization = manager.authorizationStatus
            manager.delegate = self
            manager.desiredAccuracy = kCLLocationAccuracyThreeKilometers
            if authorization == .authorizedAlways {
                manager.requestLocation()
            } else if authorization == .notDetermined && allowPrompt {
                manager.requestWhenInUseAuthorization()
            } else {
                denyLocation()
            }
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        guard manager === self.manager, manager.authorizationStatus != authorization else { return }
        refresh()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard manager === self.manager, manager.authorizationStatus == .authorizedAlways else { return }
        guard let fix = locations.last, fix.horizontalAccuracy >= 0,
              CLLocationCoordinate2DIsValid(fix.coordinate), abs(fix.timestamp.timeIntervalSinceNow) < 900 else {
            finish(nil)
            return
        }
        load(latitude: fix.coordinate.latitude, longitude: fix.coordinate.longitude)
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        guard manager === self.manager else { return }
        if (error as? CLError)?.code == .denied {
            denyLocation()
        } else {
            finish(nil)
        }
    }

    private func denyLocation() {
        request?.cancel()
        nextRefresh?.cancel()
        latest = nil
        loading = false
        locationDenied = true
    }

    private func load(latitude: Double, longitude: Double) {
        // Round before creating the task so it never captures precise coordinates.
        let url = OpenMeteo.forecastURL(latitude: latitude, longitude: longitude, timezone: city?.timezone)
        request = Task { [weak self, fetch] in
            guard !Task.isCancelled else { return }
            let result = try? await LocalWeather.decode(fetch(url))
            guard !Task.isCancelled, let self else { return }
            if let manager = self.manager, manager.authorizationStatus != .authorizedAlways {
                self.denyLocation()
            } else {
                self.finish(result)
            }
        }
    }

    private func finish(_ result: LocalWeather?) {
        latest = result.flatMap { $0.isCurrent(at: Date()) ? $0 : nil }
        failed = latest == nil
        loading = false
        // A wall deadline becomes due during sleep, so a missed refresh runs on wake.
        let work = DispatchWorkItem { [weak self] in self?.refresh() }
        nextRefresh = work
        let delay = latest.map { min(900, max(1, $0.expiresAt.timeIntervalSinceNow)) } ?? 120
        DispatchQueue.main.asyncAfter(wallDeadline: .now() + delay, execute: work)
    }
}

// Core Location delivers callbacks on the main run loop where we create the manager.
#if compiler(>=6.0)
extension WeatherStore: @preconcurrency CLLocationManagerDelegate {}
#else
extension WeatherStore: CLLocationManagerDelegate {}
#endif
