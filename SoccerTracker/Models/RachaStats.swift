import Foundation

/// Os números de um jogador somando todas as partidas do racha.
struct PlayerStanding: Identifiable {
    let player: Player
    let goals: Int
    let assists: Int
    let ownGoals: Int

    var id: UUID { player.id }
    var contributions: Int { goals + assists }
    var teamName: String { player.team?.name ?? "—" }
}

/// A campanha de um time nas partidas encerradas do racha (como numa
/// tabela de campeonato).
struct TeamStanding: Identifiable {
    let team: Team
    let played: Int
    let won: Int
    let drawn: Int
    let lost: Int
    let goalsFor: Int
    let goalsAgainst: Int

    var id: UUID { team.id }
    /// 3 pontos por vitória, 1 por empate.
    var points: Int { won * 3 + drawn }
    var goalDifference: Int { goalsFor - goalsAgainst }
}

/// As estatísticas do racha. Ficam numa extensão separada para o arquivo
/// do modelo `Racha` continuar curto.
extension Racha {

    /// Todos os jogadores, ordenados por gols, depois assistências, depois
    /// nome.
    var playerStandings: [PlayerStanding] {
        allPlayers
            .map { player in
                PlayerStanding(
                    player: player,
                    goals: goals(scoredBy: player),
                    assists: assists(by: player),
                    ownGoals: ownGoals(by: player)
                )
            }
            .sorted { lhs, rhs in
                if lhs.goals != rhs.goals { return lhs.goals > rhs.goals }
                if lhs.assists != rhs.assists { return lhs.assists > rhs.assists }
                return lhs.player.name.localizedStandardCompare(rhs.player.name) == .orderedAscending
            }
    }

    /// A artilharia: só quem marcou, do que mais fez gol para o que menos fez.
    var scorers: [PlayerStanding] {
        playerStandings.filter { $0.goals > 0 }
    }

    /// Ranking de assistências: só quem deu passe para gol.
    var assisters: [PlayerStanding] {
        playerStandings
            .filter { $0.assists > 0 }
            .sorted { lhs, rhs in
                if lhs.assists != rhs.assists { return lhs.assists > rhs.assists }
                return lhs.player.name.localizedStandardCompare(rhs.player.name) == .orderedAscending
            }
    }

    /// A tabela de classificação. Percorre as partidas encerradas somando
    /// jogos, vitórias, empates, derrotas e gols de cada time; depois ordena
    /// por pontos, saldo de gols, gols marcados e, por fim, nome.
    var teamStandings: [TeamStanding] {
        var played: [UUID: Int] = [:]
        var won: [UUID: Int] = [:]
        var drawn: [UUID: Int] = [:]
        var lost: [UUID: Int] = [:]
        var goalsFor: [UUID: Int] = [:]
        var goalsAgainst: [UUID: Int] = [:]

        for match in playedMatches {
            guard let home = match.homeTeam, let away = match.awayTeam else { continue }
            let homeGoals = match.homeScore
            let awayGoals = match.awayScore

            played[home.id, default: 0] += 1
            played[away.id, default: 0] += 1
            goalsFor[home.id, default: 0] += homeGoals
            goalsFor[away.id, default: 0] += awayGoals
            goalsAgainst[home.id, default: 0] += awayGoals
            goalsAgainst[away.id, default: 0] += homeGoals

            if homeGoals > awayGoals {
                won[home.id, default: 0] += 1
                lost[away.id, default: 0] += 1
            } else if awayGoals > homeGoals {
                won[away.id, default: 0] += 1
                lost[home.id, default: 0] += 1
            } else {
                drawn[home.id, default: 0] += 1
                drawn[away.id, default: 0] += 1
            }
        }

        return orderedTeams
            .map { team in
                TeamStanding(
                    team: team,
                    played: played[team.id] ?? 0,
                    won: won[team.id] ?? 0,
                    drawn: drawn[team.id] ?? 0,
                    lost: lost[team.id] ?? 0,
                    goalsFor: goalsFor[team.id] ?? 0,
                    goalsAgainst: goalsAgainst[team.id] ?? 0
                )
            }
            .sorted { lhs, rhs in
                if lhs.points != rhs.points { return lhs.points > rhs.points }
                if lhs.goalDifference != rhs.goalDifference { return lhs.goalDifference > rhs.goalDifference }
                if lhs.goalsFor != rhs.goalsFor { return lhs.goalsFor > rhs.goalsFor }
                return lhs.team.name.localizedStandardCompare(rhs.team.name) == .orderedAscending
            }
    }

    /// Os "Destaques". Só aparecem quando alguém está sozinho na frente —
    /// dois empatados no topo não fazem um artilheiro.

    var topScorer: PlayerStanding? {
        guard let best = scorers.first else { return nil }
        return scorers.filter { $0.goals == best.goals }.count == 1 ? best : nil
    }

    var topAssister: PlayerStanding? {
        guard let best = assisters.first else { return nil }
        return assisters.filter { $0.assists == best.assists }.count == 1 ? best : nil
    }

    var mostWinningTeam: TeamStanding? {
        let table = teamStandings.filter { $0.won > 0 }
        guard let best = table.max(by: { $0.won < $1.won }) else { return nil }
        return table.filter { $0.won == best.won }.count == 1 ? best : nil
    }
}
