import AppKit
import Combine

struct Pomodoro: Codable {
    enum Phase: Codable { case idle, focus, harvest, rest }
    struct Fruit: Codable {
        let date: Date
        let minutes: Int
        let golden: Bool
    }

    var focusMinutes = 25
    var shortBreak = 5
    var longBreak = 15
    var showTime = true
    var keepAwake = false
    var hideIcons = false
    var restoreIcons = false
    private(set) var phase = Phase.idle
    private(set) var history: [Fruit] = []
    private(set) var deadline: Date?
    private(set) var duration = 0
    private var frozen: TimeInterval = 0

    var paused: Bool { (phase == .focus || phase == .rest) && deadline == nil }
    var breakMinutes: Int {
        guard let last = history.last else { return shortBreak }
        return fruits(on: last.date).count.isMultiple(of: 4) ? longBreak : shortBreak
    }

    func fruits(on date: Date) -> [Fruit] {
        history.filter { Calendar.current.isDate($0.date, inSameDayAs: date) }
    }

    func remaining(at now: Date) -> Int {
        if phase == .idle { return focusMinutes * 60 }
        return max(0, Int(ceil(deadline?.timeIntervalSince(now) ?? frozen)))
    }

    mutating func start(at now: Date, rest: Bool = false) {
        phase = rest ? .rest : .focus
        duration = (rest ? breakMinutes : focusMinutes) * 60
        deadline = now.addingTimeInterval(Double(duration))
        frozen = 0
    }

    mutating func togglePause(at now: Date) {
        if let deadline {
            guard now < deadline else { return }
            frozen = deadline.timeIntervalSince(now)
            self.deadline = nil
        } else if paused {
            deadline = now.addingTimeInterval(frozen)
        }
    }

    mutating func stop() {
        phase = .idle
        deadline = nil
        frozen = 0
    }

    mutating func finishIfDue(at now: Date) {
        guard let deadline, deadline <= now else { return }
        if phase == .focus {
            history.append(Fruit(date: deadline, minutes: duration / 60, golden: Int.random(in: 0..<12) == 0))
            phase = .harvest
            self.deadline = nil
            frozen = 0
        } else {
            stop()
        }
    }
}

@MainActor
final class PomodoroClock: ObservableObject {
    static let shared = PomodoroClock()
    private let key = "pomodoro.v1"
    @Published var session: Pomodoro {
        didSet {
            UserDefaults.standard.set(try? JSONEncoder().encode(session), forKey: key)
        }
    }
    @Published private(set) var now = Date()
    @Published private(set) var warning: String?
    private var ticker: AnyCancellable?
    private var activity: NSObjectProtocol?
    private let desktop = HideDesktopIconsAdapter()

    private init() {
        session = UserDefaults.standard.data(forKey: key).flatMap {
            try? JSONDecoder().decode(Pomodoro.self, from: $0)
        } ?? Pomodoro()
        sync()
        NotificationCenter.default.addObserver(self, selector: #selector(dayChanged), name: .NSCalendarDayChanged, object: nil)
    }

    @objc private func dayChanged() { now = Date() }

    var time: String {
        let seconds = session.remaining(at: now)
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    func primary() {
        now = Date()
        switch session.phase {
        case .idle: session.start(at: now)
        case .harvest: session.start(at: now, rest: true)
        case .focus, .rest: session.togglePause(at: now)
        }
        sync()
    }

    func startNextRound() {
        guard session.phase == .harvest else { return }
        now = Date()
        session.start(at: now)
        sync()
    }

    func stop() {
        now = Date()
        if let deadline = session.deadline, deadline <= now {
            sync()
            return
        }
        session.stop()
        sync()
    }

    private func sync() {
        ticker = nil
        if let end = session.deadline, end <= now {
            session.finishIfDue(at: now)
            NSSound(named: "Glass")?.play()
        }
        if session.deadline != nil {
            ticker = Timer.publish(every: 1, on: .main, in: .common).autoconnect().sink { [weak self] date in
                guard let self, let end = self.session.deadline else { return }
                self.now = date
                if date >= end { self.sync() }
            }
        }
        applyFocus(session.phase == .focus && !session.paused)
    }

    func applyFocus(_ active: Bool) {
        if active && session.keepAwake {
            if activity == nil {
                activity = ProcessInfo.processInfo.beginActivity(options: [.idleDisplaySleepDisabled, .idleSystemSleepDisabled], reason: AppLanguage.text("番茄钟"))
            }
        } else if let activity {
            ProcessInfo.processInfo.endActivity(activity)
            self.activity = nil
        }
        warning = nil
        let hide = active && session.hideIcons
        guard hide != session.restoreIcons else { return }
        let visible = desktop.readCreateDesktop() == true
        if hide && !visible { return }
        do {
            if visible == hide { try desktop.setHidden(hide) }
            session.restoreIcons = hide
        } catch {
            warning = error.localizedDescription
        }
    }
}
