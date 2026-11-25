import Foundation
import Observation

/// Um racha: uma noite (ou tarde) de futebol num lugar, formada por várias
/// partidas curtas entre os mesmos times.
///
/// É o objeto principal do app — as partidas ficam dentro de um racha, e as
/// estatísticas (artilheiro, assistências, time que mais venceu) são somadas
/// por racha.
///
/// Desde a integração com o back-end este objeto não é mais salvo por um banco
/// local: ele é o espelho, em memória, do documento
/// `users/{uid}/rachas/{id}` do Firestore. Quem lê, escreve e mantém tudo
/// sincronizado é a `RachaStore`.
@Observable
final class Racha: Identifiable {
    /// O mesmo valor é o nome do documento no Firestore.
    let id: UUID
    var name: String
    var date: Date
    var venue: String

    /// O UID do Firebase de quem é dono deste racha. Os rachas já ficam
    /// guardados dentro da pasta da conta, então este campo serve de conferência
    /// — e é o mesmo valor que as regras do Firestore checam.
    var ownerID: String?

    /// Regras padrão que toda partida nova deste racha herda.
    var goalLimit: Int
    var lengthMinutes: Int

    /// Times e partidas vêm das subcoleções `teams` e `matches`; a
    /// `RachaStore` preenche estas listas conforme o servidor responde.
    var teams: [Team] = []
    var matches: [Match] = []

    init(
        id: UUID = UUID(),
        name: String,
        ownerID: String?,
        venue: String = "",
        goalLimit: Int = 3,
        lengthMinutes: Int = 8,
        date: Date = Date()
    ) {
        self.id = id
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
    // Tudo é contado percorrendo Racha → Partida → Gol, que é o caminho em que
    // um gol aparece uma vez só. Autor e assistente são guardados pelo id do
    // jogador, então as contas comparam ids e não objetos.

    /// Todos os gols de todas as partidas do racha.
    var allGoals: [Goal] { matches.flatMap(\.goals) }

    /// Total de gols de um jogador no racha (sem gol contra).
    func goals(scoredBy player: Player) -> Int {
        allGoals.filter { $0.scorerID == player.id && !$0.isOwnGoal }.count
    }

    /// Total de gols contra de um jogador no racha.
    func ownGoals(by player: Player) -> Int {
        allGoals.filter { $0.scorerID == player.id && $0.isOwnGoal }.count
    }

    /// Total de assistências de um jogador no racha.
    func assists(by player: Player) -> Int {
        allGoals.filter { $0.assisterID == player.id }.count
    }

    /// Os gols em que este jogador aparece (como autor ou assistente). Usado
    /// ao apagar um jogador: os gols dele saem junto.
    func goals(referencing player: Player) -> [Goal] {
        allGoals.filter { $0.scorerID == player.id || $0.assisterID == player.id }
    }
}
