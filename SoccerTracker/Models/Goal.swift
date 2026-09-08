import Foundation
import SwiftData

/// One goal in a match, with who scored it and who (optionally) assisted.
@Model
final class Goal {
    var id: UUID = UUID()

    /// Match minute. 0 means the minute wasn't recorded.
    var minute: Int = 0
    var isOwnGoal: Bool = false

    /// Keeps the timeline stable when several goals share a minute.
    var createdAt: Date = Date()

    var match: Match?
    var scorer: Player?
    var assister: Player?

    init(scorer: Player?, assister: Player? = nil, minute: Int = 0, isOwnGoal: Bool = false) {
        self.id = UUID()
        self.minute = minute
        self.isOwnGoal = isOwnGoal
        self.createdAt = Date()
        self.scorer = scorer
        self.assister = assister
    }

    /// The side the goal counts FOR. An own goal counts for the opponent.
    var creditedSide: TeamSide? {
        guard let match, let team = scorer?.team, let side = match.side(of: team) else { return nil }
        return isOwnGoal ? side.opposite : side
    }

    var minuteLabel: String { minute > 0 ? "\(minute)'" : "—" }
}
