import Foundation
import SwiftData

/// A kickabout session: one evening / afternoon of football at one place, made
/// up of several short matches between the same handful of teams.
///
/// This is the top-level object in the app — matches live inside a racha, and
/// the season-style stats (top scorer, most assists, which team won most) are
/// aggregated across it.
@Model
final class Racha {
    var id: UUID = UUID()
    var name: String = ""
    var date: Date = Date()
    var venue: String = ""

    /// The `Account.id` this kickabout belongs to. Stored as a plain id rather
    /// than a relationship — one less pair of relationships for SwiftData to
    /// wire up, and the filtering is a simple comparison.
    var ownerID: UUID?

    /// Defaults every new match in this racha inherits.
    var goalLimit: Int = 3
    var lengthMinutes: Int = 8

    @Relationship(deleteRule: .cascade, inverse: \Team.racha)
    var teams: [Team] = []

    @Relationship(deleteRule: .cascade, inverse: \Match.racha)
    var matches: [Match] = []

    init(
        name: String,
        ownerID: UUID?,
        venue: String = "",
        goalLimit: Int = 3,
        lengthMinutes: Int = 8,
        date: Date = Date()
    ) {
        self.id = UUID()
        self.name = name
        self.ownerID = ownerID
        self.venue = venue
        self.goalLimit = goalLimit
        self.lengthMinutes = lengthMinutes
        self.date = date
    }

    var formatSummary: String { "\(goalLimit) · \(lengthMinutes)" }

    var orderedTeams: [Team] {
        teams.sorted { $0.createdAt < $1.createdAt }
    }

    /// Newest match first.
    var orderedMatches: [Match] {
        matches.sorted { $0.date > $1.date }
    }

    var playedMatches: [Match] {
        matches.filter { $0.isFinished }
    }

    var liveMatch: Match? {
        matches.first { !$0.isFinished }
    }

    var allPlayers: [Player] {
        teams.flatMap(\.players)
    }

    var totalGoals: Int { allGoals.count }

    // MARK: - Counting
    //
    // Everything is counted by walking Racha → Match → Goal. That
    // chain has exactly one relationship between each pair of types, so it is
    // the only wiring SwiftData resolves unambiguously.

    var allGoals: [Goal] { matches.flatMap(\.goals) }

    func goals(scoredBy player: Player) -> Int {
        allGoals.filter { $0.scorer?.id == player.id && !$0.isOwnGoal }.count
    }

    func ownGoals(by player: Player) -> Int {
        allGoals.filter { $0.scorer?.id == player.id && $0.isOwnGoal }.count
    }

    func assists(by player: Player) -> Int {
        allGoals.filter { $0.assister?.id == player.id }.count
    }

    /// Goals that reference this player, so deleting them stays explicit
    /// rather than relying on a cascade through a relationship that doesn't
    /// exist.
    func goals(referencing player: Player) -> [Goal] {
        allGoals.filter { $0.scorer?.id == player.id || $0.assister?.id == player.id }
    }
}
