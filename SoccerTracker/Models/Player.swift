import Foundation
import Observation

/// Um jogador, que fica no mesmo time durante o racha inteiro.
///
/// O jogador é guardado dentro do documento do time, menos a foto: ela vai
/// para `users/{uid}/rachas/{racha}/photos/{jogador}`, um documento por foto.
/// Assim o documento do time continua leve e só a foto que mudou é enviada.
///
/// De propósito, o jogador NÃO guarda a lista dos próprios gols. Num gol,
/// autor e assistente são dois campos que apontam para jogadores; contar pelos
/// dois lados daria números errados. Por isso tudo é contado pelo único
/// caminho sem ambiguidade: Racha → Partida → Gol.
@Observable
final class Player: Identifiable {
    let id: UUID
    var name: String

    /// Foto do jogador (câmera ou galeria), já reduzida e em JPEG.
    var photoData: Data?

    @ObservationIgnored weak var team: Team?

    init(id: UUID = UUID(), name: String) {
        self.id = id
        self.name = name
    }

    var racha: Racha? { team?.racha }

    // MARK: - Totais no racha inteiro

    var goalCount: Int { racha?.goals(scoredBy: self) ?? 0 }
    var ownGoalCount: Int { racha?.ownGoals(by: self) ?? 0 }
    var assistCount: Int { racha?.assists(by: self) ?? 0 }

    // MARK: - Em uma partida

    /// Gols deste jogador numa partida (sem contar gol contra).
    func goals(in match: Match) -> Int {
        match.goals.filter { $0.scorerID == id && !$0.isOwnGoal }.count
    }

    /// Gols contra deste jogador numa partida.
    func ownGoals(in match: Match) -> Int {
        match.goals.filter { $0.scorerID == id && $0.isOwnGoal }.count
    }

    /// Assistências deste jogador numa partida.
    func assists(in match: Match) -> Int {
        match.goals.filter { $0.assisterID == id }.count
    }
}
