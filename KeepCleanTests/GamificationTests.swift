import XCTest

@testable import KeepClean

final class GamificationTests: XCTestCase {
    private var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()
    private let today = Date(timeIntervalSince1970: 1_798_761_600)  // 2027-01-01 UTC

    private func key(_ daysAgo: Int) -> String {
        CleaningProgress.dayKey(
            calendar.date(byAdding: .day, value: -daysAgo, to: today)!, calendar: calendar)
    }

    private func progress(sessions: Int = 0, seconds: Int = 0, days: [Int] = []) -> CleaningProgress {
        CleaningProgress(
            totalSessions: sessions, totalSeconds: seconds, cleanDays: Set(days.map(key)))
    }

    func testStreakSurvivesAnUnfinishedTodayButNotASkippedDay() {
        XCTAssertEqual(progress(days: [0, 1, 2]).currentStreak(today: today, calendar: calendar), 3)
        XCTAssertEqual(progress(days: [1, 2]).currentStreak(today: today, calendar: calendar), 2)
        XCTAssertEqual(progress(days: [2, 3]).currentStreak(today: today, calendar: calendar), 0)
    }

    func testStreakCrossesMonthAndYearBoundaries() {
        XCTAssertEqual(progress(days: Array(0..<40)).longestStreak(calendar: calendar), 40)
    }

    func testLevelThresholds() {
        XCTAssertEqual(progress(sessions: 9).level, 1)
        XCTAssertEqual(progress(sessions: 10).level, 2)
        XCTAssertEqual(progress(sessions: 30).level, 3)
        XCTAssertEqual(progress(sessions: 10).pointsToNextLevel, 200)
    }

    func testAchievementsStayUnlockedAfterStreakEnds() {
        let unlocked = progress(sessions: 1, days: [10, 11, 12])
            .unlocked(today: today, calendar: calendar)
        XCTAssertEqual(unlocked, [.firstWipe, .threeDayStreak])
    }
}
