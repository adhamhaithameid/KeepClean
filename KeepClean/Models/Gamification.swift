import Foundation

/// Local-only rewards derived from the stored cleaning stats. Nothing leaves the Mac.
struct CleaningProgress: Equatable {
    let totalSessions: Int
    let totalSeconds: Int
    /// Days with at least one completed session, as `dayKey` strings.
    let cleanDays: Set<String>

    static func dayKey(_ date: Date, calendar: Calendar = .current) -> String {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    /// Consecutive days ending today, or ending yesterday so an unfinished day does not reset it.
    func currentStreak(today: Date = Date(), calendar: Calendar = .current) -> Int {
        var day = today
        if !cleanDays.contains(Self.dayKey(day, calendar: calendar)) {
            day = calendar.date(byAdding: .day, value: -1, to: day) ?? day
        }
        var streak = 0
        while cleanDays.contains(Self.dayKey(day, calendar: calendar)) {
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return streak
    }

    var points: Int { totalSessions * 10 + totalSeconds / 6 }

    /// Level n starts at 50·n·(n−1) points: 0, 100, 300, 600, 1000…
    var level: Int {
        var n = 1
        while points >= 50 * (n + 1) * n { n += 1 }
        return n
    }

    var levelFraction: Double {
        let floor = 50 * level * (level - 1)
        let ceiling = 50 * (level + 1) * level
        return Double(points - floor) / Double(ceiling - floor)
    }

    var pointsToNextLevel: Int { 50 * (level + 1) * level - points }

    func unlocked(today: Date = Date(), calendar: Calendar = .current) -> [Achievement] {
        let streak = currentStreak(today: today, calendar: calendar)
        return Achievement.allCases.filter { achievement in
            switch achievement {
            case .firstWipe: totalSessions >= 1
            case .tenWipes: totalSessions >= 10
            case .fiftyWipes: totalSessions >= 50
            case .deepClean: totalSeconds >= 600
            case .threeDayStreak: streak >= 3 || longestStreak(calendar: calendar) >= 3
            case .weekStreak: streak >= 7 || longestStreak(calendar: calendar) >= 7
            }
        }
    }

    func longestStreak(calendar: Calendar = .current) -> Int {
        let formatter = DateFormatter()
        formatter.calendar = calendar
        formatter.timeZone = calendar.timeZone
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        var best = 0
        var run = 0
        var previous: Date?
        for date in cleanDays.compactMap(formatter.date(from:)).sorted() {
            let gap = previous.flatMap {
                calendar.dateComponents([.day], from: $0, to: date).day
            }
            run = gap == 1 ? run + 1 : 1
            best = max(best, run)
            previous = date
        }
        return best
    }
}

enum Achievement: String, CaseIterable, Identifiable {
    case firstWipe, tenWipes, fiftyWipes, deepClean, threeDayStreak, weekStreak

    var id: String { rawValue }

    var title: String {
        switch self {
        case .firstWipe: "First Wipe"
        case .tenWipes: "Regular"
        case .fiftyWipes: "Spotless"
        case .deepClean: "Deep Clean"
        case .threeDayStreak: "Warming Up"
        case .weekStreak: "Full Week"
        }
    }

    var detail: String {
        switch self {
        case .firstWipe: "Finish 1 session"
        case .tenWipes: "Finish 10 sessions"
        case .fiftyWipes: "Finish 50 sessions"
        case .deepClean: "Clean 10 minutes in total"
        case .threeDayStreak: "Clean 3 days in a row"
        case .weekStreak: "Clean 7 days in a row"
        }
    }

    var icon: String {
        switch self {
        case .firstWipe: "sparkle"
        case .tenWipes: "sparkles"
        case .fiftyWipes: "crown"
        case .deepClean: "drop"
        case .threeDayStreak: "flame"
        case .weekStreak: "calendar"
        }
    }
}
