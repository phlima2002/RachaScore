import Foundation
import Observation

/// Um dos times fixos do racha. O time mantém os mesmos jogadores em todas
/// as partidas da noite — é isso que permite dizer "quem venceu mais".
///
/// No Firestore um time é um documento em
/// `users/{uid}/rachas/{racha}/teams/{id}`. Os jogadores ficam dentro desse
/// mesmo documento, numa lista: são poucos, mudam junto com o time e assim
/// entram e saem numa gravação só.
@Observable
final class Team: Identifiable {
    let id: UUID
    var name: String
    /// Posição na lista `TeamPalette.colors` — a cor da camisa do time.
    var colorIndex: Int
    /// Mantém os times na ordem em que foram criados.
    var createdAt: Date

    var players: [Player] = []

    /// Ligação de volta para o racha. É `weak` para o racha (que guarda os
    /// times) e o time não ficarem segurando um ao outro para sempre.
    @ObservationIgnored weak var racha: Racha?

    init(id: UUID = UUID(), name: String, colorIndex: Int = 0, createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.colorIndex = colorIndex
        self.createdAt = createdAt
    }

    /// Os jogadores em ordem alfabética.
    var orderedPlayers: [Player] {
        players.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }

    /// Todas as partidas do racha em que este time jogou.
    var allMatches: [Match] {
        (racha?.matches ?? []).filter { $0.homeTeamID == id || $0.awayTeamID == id }
    }

    /// Só as partidas encerradas deste time.
    var finishedMatches: [Match] {
        allMatches.filter { $0.isFinished }
    }
}
