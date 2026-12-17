import XCTest
@testable import SwitchPanel

final class PomodoroTests: XCTestCase {
    private let start = Calendar.current.startOfDay(for: Date())

    func testPauseSurvivesRelaunchAndDoesNotRoundAwayTime() throws {
        var timer = Pomodoro()
        timer.start(at: start)
        timer.togglePause(at: start.addingTimeInterval(23.5))
        timer = try JSONDecoder().decode(Pomodoro.self, from: JSONEncoder().encode(timer))
        let later = start.addingTimeInterval(5000)
        timer.finishIfDue(at: later)
        XCTAssertTrue(timer.paused)
        XCTAssertEqual(timer.remaining(at: later), 1477)
        timer.togglePause(at: later)
        XCTAssertEqual(timer.deadline, later.addingTimeInterval(1476.5))
        timer.stop()
        timer.finishIfDue(at: later.addingTimeInterval(2000))
        XCTAssertTrue(timer.history.isEmpty)
    }

    func testLateWakeCreditsOriginalDayAndDurationOnlyOnce() {
        var timer = Pomodoro()
        timer.start(at: start)
        timer.focusMinutes = 40
        timer.finishIfDue(at: start.addingTimeInterval(1499.9))
        XCTAssertEqual(timer.phase, .focus)
        let tomorrow = start.addingTimeInterval(100000)
        timer.finishIfDue(at: tomorrow)
        timer.finishIfDue(at: tomorrow)
        XCTAssertEqual(timer.phase, .harvest)
        XCTAssertEqual(timer.fruits(on: start).map(\.minutes), [25])
        XCTAssertTrue(timer.fruits(on: tomorrow).isEmpty)
    }

    func testEndingAtHarvestKeepsFruitAndStaysIdleAfterRelaunch() throws {
        var timer = Pomodoro()
        timer.start(at: start)
        timer.finishIfDue(at: start.addingTimeInterval(1500))
        XCTAssertEqual(timer.phase, .harvest)
        timer.stop()
        timer = try JSONDecoder().decode(Pomodoro.self, from: JSONEncoder().encode(timer))
        XCTAssertEqual(timer.phase, .idle)
        XCTAssertNil(timer.deadline)
        timer.finishIfDue(at: start.addingTimeInterval(3600))
        XCTAssertEqual(timer.history.map(\.minutes), [25])
    }

    func testEveryFourthFocusEarnsLongBreakAndRestNeverAddsFruit() {
        var timer = Pomodoro()
        timer.longBreak = 17
        for i in 1...5 {
            let round = start.addingTimeInterval(Double(i * 3000))
            timer.start(at: round)
            let end = round.addingTimeInterval(1500)
            timer.finishIfDue(at: end)
            timer.start(at: end, rest: true)
            XCTAssertEqual(timer.remaining(at: end), i == 4 ? 1020 : 300)
            timer.finishIfDue(at: end.addingTimeInterval(1020))
            XCTAssertEqual(timer.phase, .idle)
            XCTAssertEqual(timer.history.count, i)
        }
    }
}
