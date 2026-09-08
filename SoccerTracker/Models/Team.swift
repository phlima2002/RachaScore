import Foundation
import SwiftData

/// One of the fixed teams inside a racha. Teams keep their squad across every
/// match of that racha, which is what makes "who won the most" answerable.
///
/// Like `Player`, this deliberately has no inverse arrays back to `Match`:
/// home and away would be two relationships to the same type, which SwiftData
/// mixes up. Matches are always read from the racha instead.
@Model
final class Team {
    var id: UUID = UUID()
    var name: String = ""
    /// Index into `TeamPalette.colors` — the team's shirt colour.
    var colorIndex: Int = 0
    /// Keeps the teams in the order they were created.
    var createdAt: Date = Date()

    var racha: Racha?

    @Relationship(deleteRule: .cascade, inverse: \Player.team)
    var players: [Player] = []

    init(name: String, colorIndex: Int = 0) {
        self.id = UUID()
        self.name = name
        self.colorIndex = colorIndex
        self.createdAt = Date()
    }

    var orderedPlayers: [Player] {
        players.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    /// Every match of the racha this team took part in.
    var allMatches: [Match] {
        (racha?.matches ?? []).filter { $0.homeTeam?.id == id || $0.awayTeam?.id == id }
    }

    var finishedMatches: [Match] {
        allMatches.filter { $0.isFinished }
    }
}
