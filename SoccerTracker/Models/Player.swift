import Foundation
import SwiftData

/// Um jogador, que fica no mesmo time durante o racha inteiro.
///
/// De propósito, o jogador NÃO guarda a lista dos próprios gols. Num gol,
/// autor e assistente apontam os dois para `Player`, e o SwiftData confunde
/// duas relações para o mesmo tipo — os totais sairiam errados sem aviso.
/// Por isso tudo é contado pelo único caminho sem ambiguidade:
/// Racha → Partida → Gol.
@Model
final class Player: Identifiable {
    var id: UUID = UUID()
    var name: String = ""

    /// Foto do jogador (câmera ou galeria), já reduzida e em JPEG.
    /// `externalStorage` deixa o SwiftData guardar a imagem fora do banco,
    /// que continua leve mesmo com muitas fotos.
    @Attribute(.externalStorage) var photoData: Data?

    var team: Team?

    init(name: String) {
        self.id = UUID()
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
        match.goals.filter { $0.scorer?.id == id && !$0.isOwnGoal }.count
    }

    /// Gols contra deste jogador numa partida.
    func ownGoals(in match: Match) -> Int {
        match.goals.filter { $0.scorer?.id == id && $0.isOwnGoal }.count
    }

    /// Assistências deste jogador numa partida.
    func assists(in match: Match) -> Int {
        match.goals.filter { $0.assister?.id == id }.count
    }
}
