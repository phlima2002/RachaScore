import Foundation
import SwiftData

/// Um gol de uma partida: quem fez, quem deu a assistência (opcional), o
/// minuto e se foi gol contra.
@Model
final class Goal {
    var id: UUID = UUID()

    /// Minuto do gol. 0 significa que o minuto não foi anotado.
    var minute: Int = 0
    var isOwnGoal: Bool = false

    /// Momento em que o gol foi registrado. Desempata a ordem quando dois
    /// gols têm o mesmo minuto.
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

    /// Para qual lado o gol conta. Descobre o time de quem chutou e, se for
    /// gol contra, entrega o gol para o adversário.
    var creditedSide: TeamSide? {
        guard let match, let team = scorer?.team, let side = match.side(of: team) else { return nil }
        return isOwnGoal ? side.opposite : side
    }

    /// Texto do minuto para a tela: "12'" ou "—" quando não foi anotado.
    var minuteLabel: String { minute > 0 ? "\(minute)'" : "—" }
}
