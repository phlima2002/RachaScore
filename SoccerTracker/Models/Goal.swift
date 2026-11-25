import Foundation
import Observation

/// Um gol de uma partida: quem fez, quem deu a assistência (opcional), o
/// minuto e se foi gol contra.
///
/// Autor e assistente são guardados pelo id do jogador, do mesmo jeito que
/// viajam no documento da partida. O objeto `Player` é procurado no racha na
/// hora de mostrar na tela.
@Observable
final class Goal: Identifiable {
    let id: UUID

    /// Minuto do gol. 0 significa que o minuto não foi anotado.
    var minute: Int
    var isOwnGoal: Bool

    /// Momento em que o gol foi registrado. Desempata a ordem quando dois
    /// gols têm o mesmo minuto.
    var createdAt: Date

    var scorerID: UUID?
    var assisterID: UUID?

    @ObservationIgnored weak var match: Match?

    init(
        id: UUID = UUID(),
        scorerID: UUID?,
        assisterID: UUID? = nil,
        minute: Int = 0,
        isOwnGoal: Bool = false,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.scorerID = scorerID
        self.assisterID = assisterID
        self.minute = minute
        self.isOwnGoal = isOwnGoal
        self.createdAt = createdAt
    }

    var scorer: Player? { resolvePlayer(scorerID) }
    var assister: Player? { resolvePlayer(assisterID) }

    /// Acha o jogador no racha da partida pelo id guardado no gol.
    private func resolvePlayer(_ playerID: UUID?) -> Player? {
        guard let playerID, let racha = match?.racha else { return nil }
        return racha.allPlayers.first { $0.id == playerID }
    }

    /// Para qual lado o gol conta. Descobre o time de quem chutou e, se for
    /// gol contra, entrega o gol para o adversário.
    var creditedSide: TeamSide? {
        guard let match, let team = scorer?.team, let side = match.side(of: team) else { return nil }
        return isOwnGoal ? side.opposite : side
    }

    /// Texto do minuto para a tela: "12'" ou "—" quando não foi anotado.
    var minuteLabel: String { minute > 0 ? "\(minute)'" : "—" }
}
