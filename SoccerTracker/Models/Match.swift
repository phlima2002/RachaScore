import Foundation
import SwiftData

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
@Model
final class Match {
    var id: UUID = UUID()
    var date: Date = Date()
    var statusRaw: String = MatchStatus.live.rawValue

    /// Copiados das regras do racha ao criar a partida; dá para mudar só
    /// nesta partida.
    var goalLimit: Int = 3
    var lengthMinutes: Int = 8

    /// Horário exato em que o cronômetro chega a zero. Fica nil enquanto a
    /// partida está pausada ou ainda não começou.
    var timerEndsAt: Date?
    /// Segundos que faltavam quando o cronômetro foi pausado. nil significa
    /// "nunca começou" — ou seja, o tempo inteiro.
    var timerRemaining: Double?

    var racha: Racha?
    var homeTeam: Team?
    var awayTeam: Team?

    @Relationship(deleteRule: .cascade, inverse: \Goal.match)
    var goals: [Goal] = []

    init(homeTeam: Team?, awayTeam: Team?, goalLimit: Int, lengthMinutes: Int, date: Date = Date()) {
        self.id = UUID()
        self.homeTeam = homeTeam
        self.awayTeam = awayTeam
        self.goalLimit = goalLimit
        self.lengthMinutes = lengthMinutes
        self.date = date
        self.statusRaw = MatchStatus.live.rawValue
    }

    /// O SwiftData guarda o status como texto (`statusRaw`); esta propriedade
    /// converte de/para o enum, que é mais seguro de usar no código.
    var status: MatchStatus {
        get { MatchStatus(rawValue: statusRaw) ?? .live }
        set { statusRaw = newValue.rawValue }
    }

    var isFinished: Bool { status == .finished }

    var formatSummary: String { "\(goalLimit) · \(lengthMinutes)" }

    // MARK: - Times

    /// O time de um lado (mandante ou visitante).
    func team(_ side: TeamSide) -> Team? {
        side == .home ? homeTeam : awayTeam
    }

    func teamName(_ side: TeamSide) -> String {
        team(side)?.name ?? "—"
    }

    /// De que lado um time está nesta partida (ou nil, se não está jogando).
    func side(of team: Team) -> TeamSide? {
        if team.id == homeTeam?.id { return .home }
        if team.id == awayTeam?.id { return .away }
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
    // fechado ou ficar em segundo plano no meio da partida.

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
