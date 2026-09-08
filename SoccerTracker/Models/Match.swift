import Foundation
import SwiftData

enum MatchStatus: String, Codable {
    case live
    case finished
}

/// One short game inside a racha: two of the racha's teams, a goal cap and a
/// countdown.
@Model
final class Match {
    var id: UUID = UUID()
    var date: Date = Date()
    var statusRaw: String = MatchStatus.live.rawValue

    /// Copied from the racha at creation, adjustable per match.
    var goalLimit: Int = 3
    var lengthMinutes: Int = 8

    /// Wall-clock instant the countdown hits zero. nil while paused or unstarted.
    var timerEndsAt: Date?
    /// Seconds left while paused. nil means "never started — full length".
    var timerRemaining: Double?

    var racha: Racha?
    var homeTeam: Team?
    var awayTeam: Team?

    @Relationship(deleteRule: .cascade, inverse: \Goal.match)
    var goals: [Goal] = []

    init(homeTeam: Team?, awayTeam: Team?, goalLimit: Int, lengthMinutes: Int, date: Date = Date()) {
        self.id = UUID()
        self.homeTeam = homeTeam
        self.awayTeam = awayTeam
        self.goalLimit = goalLimit
        self.lengthMinutes = lengthMinutes
        self.date = date
        self.statusRaw = MatchStatus.live.rawValue
    }

    var status: MatchStatus {
        get { MatchStatus(rawValue: statusRaw) ?? .live }
        set { statusRaw = newValue.rawValue }
    }

    var isFinished: Bool { status == .finished }

    var formatSummary: String { "\(goalLimit) · \(lengthMinutes)" }

    // MARK: - Teams

    func team(_ side: TeamSide) -> Team? {
        side == .home ? homeTeam : awayTeam
    }

    func teamName(_ side: TeamSide) -> String {
        team(side)?.name ?? "—"
    }

    func side(of team: Team) -> TeamSide? {
        if team.id == homeTeam?.id { return .home }
        if team.id == awayTeam?.id { return .away }
        return nil
    }

    func squad(_ side: TeamSide) -> [Player] {
        team(side)?.orderedPlayers ?? []
    }

    var allPlayers: [Player] { squad(.home) + squad(.away) }

    // MARK: - Score

    func score(_ side: TeamSide) -> Int {
        goals.filter { $0.creditedSide == side }.count
    }

    var homeScore: Int { score(.home) }
    var awayScore: Int { score(.away) }
    var scoreline: String { "\(homeScore) – \(awayScore)" }

    var timeline: [Goal] {
        goals.sorted { lhs, rhs in
            if lhs.minute != rhs.minute { return lhs.minute < rhs.minute }
            return lhs.createdAt < rhs.createdAt
        }
    }

    // MARK: - Result

    var isDraw: Bool { homeScore == awayScore }

    var winningTeam: Team? {
        if homeScore > awayScore { return homeTeam }
        if awayScore > homeScore { return awayTeam }
        return nil
    }

    var leadingSide: TeamSide? {
        guard homeScore != awayScore else { return nil }
        return homeScore > awayScore ? .home : .away
    }

    var isGoalLimitReached: Bool { max(homeScore, awayScore) >= goalLimit }

    var capWinner: TeamSide? { isGoalLimitReached ? leadingSide : nil }

    // MARK: - Countdown

    var totalSeconds: Double { Double(lengthMinutes * 60) }

    var remainingSeconds: Double {
        if let timerEndsAt { return max(0, timerEndsAt.timeIntervalSinceNow) }
        return timerRemaining ?? totalSeconds
    }

    var hasTimerStarted: Bool { timerEndsAt != nil || timerRemaining != nil }
    var isTimerRunning: Bool { timerEndsAt != nil && remainingSeconds > 0 }
    var isTimeUp: Bool { hasTimerStarted && remainingSeconds <= 0 }

    func startTimer() {
        guard remainingSeconds > 0 else { return }
        timerEndsAt = Date().addingTimeInterval(remainingSeconds)
        timerRemaining = nil
    }

    func pauseTimer() {
        timerRemaining = remainingSeconds
        timerEndsAt = nil
    }

    func resetTimer() {
        timerEndsAt = nil
        timerRemaining = nil
    }
}
