import Foundation
import Observation

/// Situação da partida: rolando ou encerrada.
enum MatchStatus: String, Codable {
    case live
    case finished
}

/// Uma partida curta dentro de um racha: dois times do racha, um limite de
/// gols e um cronômetro.
///
/// O placar não é guardado — é sempre calculado contando os gols. Assim ele
/// nunca fica diferente da lista de gols.
///
/// No Firestore a partida é um documento em
/// `users/{uid}/rachas/{racha}/matches/{id}`, e os gols ficam numa lista
/// dentro dele: um gol nunca existe sozinho, e gravar os dois juntos evita o
/// placar aparecer num celular antes do gol que o explica.
@Observable
final class Match: Identifiable {
    let id: UUID
    var date: Date
    var statusRaw: String

    /// Copiados das regras do racha ao criar a partida; dá para mudar só
    /// nesta partida.
    var goalLimit: Int
    var lengthMinutes: Int

    /// Horário exato em que o cronômetro chega a zero. Fica nil enquanto a
    /// partida está pausada ou ainda não começou.
    var timerEndsAt: Date?
    /// Segundos que faltavam quando o cronômetro foi pausado. nil significa
    /// "nunca começou" — ou seja, o tempo inteiro.
    var timerRemaining: Double?

    /// Os dois times são guardados pelo id, e não pelo objeto: é assim que
    /// eles viajam no documento, e o time em si já está no racha.
    var homeTeamID: UUID?
    var awayTeamID: UUID?

    var goals: [Goal] = []

    @ObservationIgnored weak var racha: Racha?

    init(
        id: UUID = UUID(),
        homeTeam: Team?,
        awayTeam: Team?,
        goalLimit: Int,
        lengthMinutes: Int,
        date: Date = Date()
    ) {
        self.id = id
        self.homeTeamID = homeTeam?.id
        self.awayTeamID = awayTeam?.id
        self.goalLimit = goalLimit
        self.lengthMinutes = lengthMinutes
        self.date = date
        self.statusRaw = MatchStatus.live.rawValue
    }

    /// O status viaja como texto no documento; esta propriedade converte
    /// de/para o enum, que é mais seguro de usar no código.
    var status: MatchStatus {
        get { MatchStatus(rawValue: statusRaw) ?? .live }
        set { statusRaw = newValue.rawValue }
    }

    var isFinished: Bool { status == .finished }

    var formatSummary: String { "\(goalLimit) · \(lengthMinutes)" }

    /// Tudo que é gravado no documento da partida, junto num texto só. A tela
    /// da partida observa este valor: mudou alguma coisa, a `RachaStore` salva.
    /// Assim os botões (cronômetro, encerrar, reabrir) não precisam lembrar de
    /// salvar cada um por conta própria.
    var saveSignature: String {
        let fim = timerEndsAt.map { String($0.timeIntervalSince1970) } ?? "-"
        let resto = timerRemaining.map { String($0) } ?? "-"
        return "\(statusRaw)|\(goalLimit)|\(lengthMinutes)|\(fim)|\(resto)|\(goals.count)"
    }

    // MARK: - Times

    /// O time de um lado (mandante ou visitante).
    func team(_ side: TeamSide) -> Team? {
        resolveTeam(side == .home ? homeTeamID : awayTeamID)
    }

    var homeTeam: Team? { resolveTeam(homeTeamID) }
    var awayTeam: Team? { resolveTeam(awayTeamID) }

    /// Acha o time dentro do racha pelo id guardado na partida.
    private func resolveTeam(_ teamID: UUID?) -> Team? {
        guard let teamID else { return nil }
        return racha?.teams.first { $0.id == teamID }
    }

    func teamName(_ side: TeamSide) -> String {
        team(side)?.name ?? "—"
    }

    /// De que lado um time está nesta partida (ou nil, se não está jogando).
    func side(of team: Team) -> TeamSide? {
        if team.id == homeTeamID { return .home }
        if team.id == awayTeamID { return .away }
        return nil
    }

    /// Os jogadores de um lado, em ordem alfabética.
    func squad(_ side: TeamSide) -> [Player] {
        team(side)?.orderedPlayers ?? []
    }

    var allPlayers: [Player] { squad(.home) + squad(.away) }

    // MARK: - Placar

    /// Gols de um lado: conta os gols creditados a ele (inclui gols contra
    /// feitos pelo adversário).
    func score(_ side: TeamSide) -> Int {
        goals.filter { $0.creditedSide == side }.count
    }

    var homeScore: Int { score(.home) }
    var awayScore: Int { score(.away) }
    var scoreline: String { "\(homeScore) – \(awayScore)" }

    /// Os gols em ordem: pelo minuto e, no empate, pela hora do registro.
    var timeline: [Goal] {
        goals.sorted { lhs, rhs in
            if lhs.minute != rhs.minute { return lhs.minute < rhs.minute }
            return lhs.createdAt < rhs.createdAt
        }
    }

    // MARK: - Resultado

    var isDraw: Bool { homeScore == awayScore }

    var winningTeam: Team? {
        if homeScore > awayScore { return homeTeam }
        if awayScore > homeScore { return awayTeam }
        return nil
    }

    var leadingSide: TeamSide? {
        guard homeScore != awayScore else { return nil }
        return homeScore > awayScore ? .home : .away
    }

    /// Algum time chegou no limite de gols? É isso que encerra a partida.
    var isGoalLimitReached: Bool { max(homeScore, awayScore) >= goalLimit }

    /// Quem venceu por chegar no limite de gols (nil se ninguém chegou).
    var capWinner: TeamSide? { isGoalLimitReached ? leadingSide : nil }

    // MARK: - Cronômetro
    //
    // O cronômetro não conta segundo a segundo. Ao dar play, guarda o horário
    // em que o tempo vai acabar (`timerEndsAt`); o que falta é sempre "esse
    // horário menos agora". Por isso o tempo continua certo mesmo se o app for
    // fechado, ficar em segundo plano — ou for aberto em outro celular.

    var totalSeconds: Double { Double(lengthMinutes * 60) }

    /// Quantos segundos faltam. Rodando: calcula a partir do horário final.
    /// Pausado: usa o que foi guardado. Nunca começou: o tempo inteiro.
    var remainingSeconds: Double {
        if let timerEndsAt { return max(0, timerEndsAt.timeIntervalSinceNow) }
        return timerRemaining ?? totalSeconds
    }

    var hasTimerStarted: Bool { timerEndsAt != nil || timerRemaining != nil }
    var isTimerRunning: Bool { timerEndsAt != nil && remainingSeconds > 0 }
    /// O tempo acabou? É a outra condição que encerra a partida.
    var isTimeUp: Bool { hasTimerStarted && remainingSeconds <= 0 }

    /// Dá play: marca o horário em que o tempo vai acabar.
    func startTimer() {
        guard remainingSeconds > 0 else { return }
        timerEndsAt = Date().addingTimeInterval(remainingSeconds)
        timerRemaining = nil
    }

    /// Pausa: guarda quantos segundos faltam e para de contar.
    func pauseTimer() {
        timerRemaining = remainingSeconds
        timerEndsAt = nil
    }

    /// Zera: volta o cronômetro para o tempo inteiro, sem estar rodando.
    func resetTimer() {
        timerEndsAt = nil
        timerRemaining = nil
    }
}
