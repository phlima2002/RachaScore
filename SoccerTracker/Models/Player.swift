import Foundation
import SwiftData

/// A player, belonging to one team for the whole racha.
///
/// Deliberately has NO inverse relationships back to `Goal`.
/// A model with two relationships to the same destination type (scorer and
/// assister both point at Player) gets them mixed up by SwiftData, which
/// silently corrupts any total read off those arrays. Everything is therefore
/// counted from the one unambiguous chain: Racha → Match → Goal.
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

    // MARK: - Totals across the whole racha

    var goalCount: Int { racha?.goals(scoredBy: self) ?? 0 }
    var ownGoalCount: Int { racha?.ownGoals(by: self) ?? 0 }
    var assistCount: Int { racha?.assists(by: self) ?? 0 }
    // MARK: - Per-match

    func goals(in match: Match) -> Int {
        match.goals.filter { $0.scorer?.id == id && !$0.isOwnGoal }.count
    }

    func ownGoals(in match: Match) -> Int {
        match.goals.filter { $0.scorer?.id == id && $0.isOwnGoal }.count
    }

    func assists(in match: Match) -> Int {
        match.goals.filter { $0.assister?.id == id }.count
    }
}
