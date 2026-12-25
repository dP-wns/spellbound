import Foundation

/// The user's own goal, from their screen-time guess in setup. It is a goal, never a promised or average result.
enum ScrollGoal {
    static let hoursKey = "guessHours"

    /// Heavy scrollers aim for 2 hours less a day. Nobody is asked to cut more than half of a small number.
    static func minutes(forHours h: Double) -> Int { h == 0 || h >= 4 ? 120 : h >= 2 ? 60 : 30 }
    static func text(forHours h: Double) -> String {
        switch minutes(forHours: h) { case 120: return "2 hours"; case 60: return "1 hour"; default: return "30 minutes" }
    }
    /// Minutes a day, added up over a year, as full 24-hour days.
    static func daysPerYear(forHours h: Double) -> Int { minutes(forHours: h) * 365 / 1440 }
}
