import Combine
import SwiftUI

enum PanelMode: String, Codable, CaseIterable {
    case focus, fishing, ride
}

enum Route: String, Codable, CaseIterable {
    case coast, forest
    var name: LocalizedStringKey { self == .coast ? "海岸公路" : "山间松林" }
}

enum IslandItem: Int, Codable, CaseIterable {
    case flowers = 1, wheel, cat
    var image: String {
        switch self {
        case .flowers: return "Garden"
        case .wheel: return "Spinner"
        case .cat: return "Companion"
        }
    }
}

enum PondFish: Int, Codable, CaseIterable {
    case goldfish, koi, moon, violet, jellyfish

    var image: String { "Catch\(rawValue)" }

    var name: LocalizedStringKey {
        switch self {
        case .goldfish: return "小金鱼"
        case .koi: return "红白锦鲤"
        case .moon: return "月光鱼"
        case .violet: return "紫霞鱼"
        case .jellyfish: return "雨滴水母"
        }
    }

    static func catchAt(_ sky: IslandSky) -> PondFish {
        if Bool.random() {
            if sky.condition == .rain || sky.condition == .storm { return .jellyfish }
            if sky.twilight > 0.35 { return .violet }
            if sky.daylight < 0.5 { return .moon }
        }
        return allCases.randomElement() ?? .goldfish
    }
}

struct Outing: Codable {
    let minutes: Int
    let route: Route?
    var started: Date?
    private var accumulated: TimeInterval = 0
    var collected = 0
    var catchOfDay: PondFish?

    init(minutes: Int, route: Route?, at date: Date) {
        self.minutes = minutes
        self.route = route
        started = date
    }

    var finished: Bool { minutes != 0 && collected > 0 }
    var running: Bool { started != nil }
    private var nextInterval: TimeInterval = 300
    private var nextCatch: TimeInterval { minutes == 0 ? nextInterval : Double(minutes * 60) }

    func elapsed(at date: Date) -> TimeInterval {
        accumulated + (started.map { max(0, date.timeIntervalSince($0)) } ?? 0)
    }

    func time(at date: Date) -> String {
        let seconds = Int(elapsed(at: date))
        let value = minutes == 0 ? seconds : max(0, minutes * 60 - seconds)
        return String(format: "%02d:%02d", value / 60, value % 60)
    }

    func biting(at date: Date) -> Bool {
        route == nil && running && elapsed(at: date) >= nextCatch - 30
    }

    func due(at date: Date) -> Bool { running && elapsed(at: date) >= nextCatch }

    mutating func complete(at date: Date) {
        collected += 1
        if finished {
            pause(at: date)
        } else {
            // A long sleep earns one souvenir, not a backlog of unattended trips.
            nextInterval = (floor((elapsed(at: date) + 30) / 300) + 1) * 300
        }
    }

    mutating func pause(at date: Date) {
        accumulated = elapsed(at: date)
        started = nil
    }
}

struct Island: Codable {
    struct Postcard: Codable {
        let date: Date
        let sky: IslandSky
        var visits: Int
    }

    var mode = PanelMode.focus
    var minutes = 5
    var trips: [PanelMode: Outing] = [:]
    var fish: [PondFish: Int] = [:]
    var postcards: [Route: Postcard] = [:]
    var owned = Set<IslandItem>()
    var placed = Set<IslandItem>()

    var trip: Outing? { trips[mode] }

    func balance(harvest: Int) -> Int { harvest - owned.reduce(0) { $0 + $1.rawValue } }

    mutating func toggle(_ item: IslandItem, harvest: Int) {
        if !owned.contains(item) {
            guard balance(harvest: harvest) >= item.rawValue else { return }
            owned.insert(item)
        }
        if !placed.insert(item).inserted { placed.remove(item) }
    }

    mutating func collect(at date: Date, sky: IslandSky, reel: Bool = false) {
        guard var trip, trip.due(at: date) || (reel && trip.biting(at: date)) else { return }
        if let route = trip.route {
            postcards[route] = Postcard(date: date, sky: sky, visits: (postcards[route]?.visits ?? 0) + 1)
        } else {
            let caught = PondFish.catchAt(sky)
            fish[caught, default: 0] += 1
            trip.catchOfDay = caught
        }
        trip.complete(at: date)
        trips[mode] = trip
    }
}

@MainActor
final class IslandStore: ObservableObject {
    static let shared = IslandStore()
    private let key = "island.v1"
    @Published var island: Island {
        didSet { UserDefaults.standard.set(try? JSONEncoder().encode(island), forKey: key) }
    }
    @Published private(set) var now = Date()
    private var ticker: AnyCancellable?

    private init() {
        island = UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(Island.self, from: $0) } ?? Island()
        tick()
        updateTimer()
    }

    func select(_ mode: PanelMode) {
        guard mode != island.mode else { return }
        tick()
        if island.mode == .focus {
            let clock = PomodoroClock.shared
            if clock.session.deadline != nil { clock.primary() }
        } else if island.trip?.running == true {
            let previous = island.mode
            island.trips[previous]?.pause(at: now)
        }
        island.mode = mode
        updateTimer()
    }

    func start(route: Route? = nil) {
        now = Date()
        let mode = island.mode
        island.trips[mode] = Outing(minutes: island.minutes, route: route, at: now)
        updateTimer()
    }

    func togglePause() {
        tick()
        guard let trip = island.trip, !trip.finished else { return }
        let mode = island.mode
        if trip.running { island.trips[mode]?.pause(at: now) }
        else { island.trips[mode]?.started = now }
        updateTimer()
    }

    func end() {
        tick()
        let mode = island.mode
        island.trips[mode] = nil
        updateTimer()
    }

    func tick(reel: Bool = false) {
        now = Date()
        guard island.trip?.due(at: now) == true || reel else { return }
        island.collect(at: now, sky: WeatherStore.shared.sky(at: now), reel: reel)
        if island.trip?.finished == true { ticker = nil }
    }

    private func updateTimer() {
        ticker = nil
        if island.trip?.running == true {
            ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect().sink { [weak self] _ in self?.tick() }
        }
    }
}
