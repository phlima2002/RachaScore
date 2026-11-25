import Foundation
import SwiftData

/// Um racha: uma noite (ou tarde) de futebol num lugar, formada por várias
/// partidas curtas entre os mesmos times.
///
/// É o objeto principal do app — as partidas ficam dentro de um racha, e as
/// estatísticas (artilheiro, assistências, time que mais venceu) são somadas
/// por racha.
@Model
final class Racha {
    var id: UUID = UUID()
    var name: String = ""
    var date: Date = Date()
    var venue: String = ""

    /// O UID do Firebase de quem é dono deste racha. É texto, e não relação,
    /// para o filtro "cada conta vê só os seus rachas" ser uma comparação
    /// direta — e é o mesmo valor que as regras do Firestore conferem.
    var ownerID: String?

    /// Regras padrão que toda partida nova deste racha herda.
    var goalLimit: Int = 3
    var lengthMinutes: Int = 8

    @Relationship(deleteRule: .cascade, inverse: \Team.racha)
    var teams: [Team] = []

    @Relationship(deleteRule: .cascade, inverse: \Match.racha)
    var matches: [Match] = []

    init(
        name: String,
        ownerID: String?,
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

    /// Os times na ordem em que foram criados.
    var orderedTeams: [Team] {
        teams.sorted { $0.createdAt < $1.createdAt }
    }

    /// Partidas da mais nova para a mais antiga.
    var orderedMatches: [Match] {
        matches.sorted { $0.date > $1.date }
    }

    /// Só as partidas encerradas (as que contam na classificação).
    var playedMatches: [Match] {
        matches.filter { $0.isFinished }
    }

    /// A partida que está rolando agora, se houver.
    var liveMatch: Match? {
        matches.first { !$0.isFinished }
    }

    var allPlayers: [Player] {
        teams.flatMap(\.players)
    }

    var totalGoals: Int { allGoals.count }

    // MARK: - Contagens
    //
    // Tudo é contado percorrendo Racha → Partida → Gol. Esse caminho tem
    // exatamente uma relação entre cada par de tipos, então é o único que o
    // SwiftData resolve sem confusão (veja o comentário em `Player`).

    /// Todos os gols de todas as partidas do racha.
    var allGoals: [Goal] { matches.flatMap(\.goals) }

    /// Total de gols de um jogador no racha (sem gol contra).
    func goals(scoredBy player: Player) -> Int {
        allGoals.filter { $0.scorer?.id == player.id && !$0.isOwnGoal }.count
    }

    /// Total de gols contra de um jogador no racha.
    func ownGoals(by player: Player) -> Int {
        allGoals.filter { $0.scorer?.id == player.id && $0.isOwnGoal }.count
    }

    /// Total de assistências de um jogador no racha.
    func assists(by player: Player) -> Int {
        allGoals.filter { $0.assister?.id == player.id }.count
    }

    /// Os gols em que este jogador aparece (como autor ou assistente). Usado
    /// ao apagar um jogador: os gols dele são apagados à mão, porque não há
    /// relação que faça isso automaticamente.
    func goals(referencing player: Player) -> [Goal] {
        allGoals.filter { $0.scorer?.id == player.id || $0.assister?.id == player.id }
    }
}
