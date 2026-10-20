import SwiftUI
import SwiftData

/// Fim de jogo: placar final, horário, formato, gols e o que cada jogador
/// fez. Dá para reabrir a partida para corrigir um gol errado.
struct MatchDetailView: View {
    @Bindable var match: Match

    var body: some View {
        List {
            Section {
                ScoreboardView(match: match)
                    .listRowInsets(EdgeInsets(top: Espaco.s, leading: Espaco.s, bottom: Espaco.s, trailing: Espaco.s))
                    .listRowBackground(Color.clear)
            }

            Section("Detalhes") {
                LabeledContent("Horário", value: match.date.appFormatted(date: .omitted, time: .shortened))
                LabeledContent(
                    "Formato",
                    value: String(localized: "Até \(match.goalLimit) gols · \(match.lengthMinutes) min")
                )
            }

            Section("Gols") {
                if match.goals.isEmpty {
                    Text("Sem gols.")
                        .foregroundStyle(Color.textoSecundario)
                } else {
                    ForEach(match.timeline) { goal in
                        GoalTimelineRow(goal: goal, match: match)
                    }
                }
            }

            playerSection(.home)
            playerSection(.away)
        }
        .navigationTitle("Fim de jogo")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    // Zera o cronômetro junto: sem isso a partida reaberta
                    // ainda estaria com o tempo esgotado e encerraria de novo
                    // no primeiro segundo.
                    match.resetTimer()
                    match.status = .live
                } label: {
                    Label("Reabrir partida", systemImage: "arrow.uturn.backward")
                }
            }
        }
    }

    /// Os jogadores de um time, com quem fez mais gols primeiro.
    private func playerSection(_ side: TeamSide) -> some View {
        Section {
            let squad = match.squad(side).sorted { lhs, rhs in
                let lhsGoals = lhs.goals(in: match)
                let rhsGoals = rhs.goals(in: match)
                if lhsGoals != rhsGoals { return lhsGoals > rhsGoals }
                return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
            }
            if squad.isEmpty {
                Text("Sem jogadores.")
                    .foregroundStyle(Color.textoSecundario)
            } else {
                ForEach(squad) { player in
                    HStack {
                        Text(player.name)
                        Spacer(minLength: 8)
                        let goals = player.goals(in: match)
                        let assists = player.assists(in: match)
                        if goals > 0 || assists > 0 {
                            Text(resumoDeGols(gols: goals, assistencias: assists))
                                .font(.subheadline.monospacedDigit())
                                .foregroundStyle(Color.textoSecundario)
                        }
                    }
                    .padding(.vertical, Espaco.xxs)
                }
            }
        } header: {
            TeamBadge(team: match.team(side), font: .footnote)
        }
    }
}
