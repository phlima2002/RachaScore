import Foundation
import SwiftData

/// Um dos times fixos do racha. O time mantém os mesmos jogadores em todas
/// as partidas da noite — é isso que permite dizer "quem venceu mais".
///
/// Assim como `Player`, o time não guarda a lista das próprias partidas:
/// mandante e visitante seriam duas relações para o mesmo tipo, que o
/// SwiftData confunde. As partidas são sempre lidas a partir do racha.
@Model
final class Team {
    var id: UUID = UUID()
    var name: String = ""
    /// Posição na lista `TeamPalette.colors` — a cor da camisa do time.
    var colorIndex: Int = 0
    /// Mantém os times na ordem em que foram criados.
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

    /// Os jogadores em ordem alfabética.
    var orderedPlayers: [Player] {
        players.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    /// Todas as partidas do racha em que este time jogou.
    var allMatches: [Match] {
        (racha?.matches ?? []).filter { $0.homeTeam?.id == id || $0.awayTeam?.id == id }
    }

    /// Só as partidas encerradas deste time.
    var finishedMatches: [Match] {
        allMatches.filter { $0.isFinished }
    }
}
