import SwiftUI

/// A partida enquanto está rolando: placar, cronômetro, botões de gol, lista
/// de gols e elencos.
///
/// O encerramento automático (limite de gols ou tempo) fica na `MatchScreen`,
/// que também é quem manda salvar a partida no servidor; o botão "Encerrar
/// agora" daqui é só para terminar antes da hora.
struct LiveMatchView: View {
    @Environment(RachaStore.self) private var loja
    @Bindable var match: Match

    @State private var goalEntrySide: TeamSide?
    @State private var confirmingFinish = false
    /// Aviso de "gol registrado" / "gol desfeito".
    @State private var aviso: Aviso?

    var body: some View {
        List {
            Section {
                ScoreboardView(match: match)
                    .listRowInsets(EdgeInsets(top: Espaco.s, leading: Espaco.s, bottom: Espaco.s, trailing: Espaco.s))
                    .listRowBackground(Color.clear)
            }

            Section {
                MatchTimerView(match: match)
                    .listRowInsets(EdgeInsets(top: Espaco.l, leading: Espaco.l, bottom: Espaco.l, trailing: Espaco.l))
            }

            Section {
                HStack(spacing: Espaco.m) {
                    goalButton(for: .home)
                    goalButton(for: .away)
                }
                .listRowInsets(EdgeInsets(top: Espaco.m, leading: Espaco.m, bottom: Espaco.m, trailing: Espaco.m))

                if let last = match.timeline.last {
                    Button(role: .destructive) {
                        loja.apagar(last, de: match)
                    } label: {
                        Label("Desfazer último gol (\(last.scorer?.name ?? "desconhecido"))",
                              systemImage: "arrow.uturn.backward")
                    }
                }
            }

            Section("Gols") {
                if match.goals.isEmpty {
                    Text("Nenhum gol ainda.")
                        .foregroundStyle(Color.textoSecundario)
                } else {
                    ForEach(match.timeline) { goal in
                        GoalTimelineRow(goal: goal, match: match)
                    }
                    .onDelete(perform: deleteGoals)
                }
            }

            squadSection(.home)
            squadSection(.away)

            Section {
                Button {
                    confirmingFinish = true
                } label: {
                    Label("Encerrar agora", systemImage: "flag.checkered")
                        .labelStyle(.adaptavel)
                        .frame(maxWidth: .infinity)
                }
                // Botão secundário: encerrar antes da hora não é a ação
                // principal da tela, então não usa o verde cheio.
                .buttonStyle(.bordered)
                .controlSize(.large)
                .listRowBackground(Color.clear)
            }
        }
        .navigationTitle("\(match.teamName(.home)) x \(match.teamName(.away))")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $goalEntrySide) { side in
            GoalEntrySheet(match: match, side: side)
        }
        // Retorno de sucesso: ao entrar um gol novo, mostra quem marcou e o
        // placar; ao desfazer, avisa também.
        .onChange(of: match.goals.count) { antes, depois in
            if depois > antes, let gol = match.goals.max(by: { $0.createdAt < $1.createdAt }) {
                let autor = gol.scorer?.name ?? String(localized: "desconhecido")
                let tipo = gol.isOwnGoal ? String(localized: "Gol contra de") : String(localized: "Gol de")
                aviso = .sucesso("\(tipo) \(autor) · \(match.homeScore) × \(match.awayScore)")
            } else if depois < antes {
                aviso = .sucesso(String(localized: "Gol desfeito · \(match.homeScore) × \(match.awayScore)"))
            }
        }
        .aviso($aviso)
        .confirmationDialog(
            String(localized: "Encerrar a partida agora?"),
            isPresented: $confirmingFinish,
            titleVisibility: .visible
        ) {
            Button("Encerrar agora") {
                match.pauseTimer()
                match.status = .finished
            }
            Button("Cancelar", role: .cancel) { }
        } message: {
            Text("O placar final vai ficar \(match.teamName(.home)) \(match.homeScore) — \(match.awayScore) \(match.teamName(.away)). Dá para reabrir depois.")
        }
    }

    // MARK: - Partes da tela

    /// O botão "Gol" de um time: abre a folha para registrar quem marcou.
    private func goalButton(for side: TeamSide) -> some View {
        Button {
            goalEntrySide = side
        } label: {
            VStack(spacing: Espaco.xs) {
                Image(systemName: "soccerball")
                    .font(.title3)
                Text("Gol")
                    .font(.subheadline.weight(.semibold))
                // A bolinha fica na altura da primeira linha do nome.
                HStack(alignment: .firstTextBaseline, spacing: Espaco.xs) {
                    BolinhaNaLinha(color: match.team(side)?.color ?? Color.secondary, font: .caption, size: 7)
                    Text(match.teamName(side))
                        .font(.caption)
                        .foregroundStyle(Color.textoSecundario)
                        .multilineTextAlignment(.center)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Espaco.m)
        }
        .buttonStyle(.bordered)
        // VoiceOver: "Marcar gol do Coletes", em vez do ícone, "Gol" e o nome lidos soltos.
        .accessibilityLabel(String(localized: "Marcar gol do \(match.teamName(side))"))
        .disabled(match.squad(side).isEmpty)
    }

    /// O elenco de um time, com gols e assistências de cada um nesta partida.
    private func squadSection(_ side: TeamSide) -> some View {
        Section {
            let squad = match.squad(side)
            if squad.isEmpty {
                Text("Esse time não tem jogadores.")
                    .foregroundStyle(Color.textoSecundario)
            } else {
                ForEach(squad) { player in
                    LinhaAdaptavel {
                        Text(player.name)
                        EspacadorAdaptavel()
                        let goals = player.goals(in: match)
                        let assists = player.assists(in: match)
                        if goals > 0 || assists > 0 {
                            Text(resumoDeGols(gols: goals, assistencias: assists))
                                .font(.caption)
                                .foregroundStyle(Color.textoSecundario)
                        }
                    }
                }
            }
        } header: {
            TeamBadge(team: match.team(side), font: .footnote)
        }
    }

    // MARK: - Ações

    /// Apaga gols arrastando a linha para o lado.
    private func deleteGoals(at offsets: IndexSet) {
        let ordered = match.timeline
        for index in offsets {
            loja.apagar(ordered[index], de: match)
        }
    }
}
