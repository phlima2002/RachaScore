import SwiftUI
import SwiftData

/// A kickabout: its teams, every match played in it, and the way in to the
/// end-of-night stats.
struct RachaDetailView: View {
    @Environment(\.modelContext) private var context
    @Bindable var racha: Racha

    @State private var showingNewMatch = false
    @State private var pendingMatch: Match?

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 10) {
                        Label(racha.date.appFormatted(), systemImage: "calendar")
                        if !racha.venue.isEmpty {
                            Label(racha.venue, systemImage: "mappin.and.ellipse")
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)

                    Label("Até \(racha.goalLimit) gols · \(racha.lengthMinutes) min", systemImage: "flag.checkered")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    HStack(spacing: 14) {
                        ForEach(racha.orderedTeams) { team in
                            TeamBadge(team: team, font: .caption.weight(.medium))
                        }
                    }
                    .padding(.top, 2)
                }
                .padding(.vertical, 4)
            }

            Section {
                Button {
                    showingNewMatch = true
                } label: {
                    Label("Nova partida", systemImage: "plus.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .listRowBackground(Color.clear)
                .disabled(racha.teams.count < 2)
            } footer: {
                if racha.teams.count < 2 {
                    Text("Cadastre pelo menos dois times antes de começar uma partida.")
                }
            }

            Section("Partidas") {
                if racha.matches.isEmpty {
                    Text("Nenhuma partida ainda.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(racha.orderedMatches) { match in
                        NavigationLink {
                            MatchScreen(match: match)
                        } label: {
                            MatchRow(match: match)
                        }
                    }
                    .onDelete(perform: deleteMatches)
                }
            }

            Section("Times") {
                ForEach(racha.orderedTeams) { team in
                    NavigationLink {
                        TeamEditView(team: team)
                    } label: {
                        HStack {
                            TeamBadge(team: team)
                            Spacer()
                            Text("\(team.players.count)")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }

            Section {
                NavigationLink {
                    RachaStatsView(racha: racha)
                } label: {
                    Label("Estatísticas do racha", systemImage: "chart.bar.fill")
                }
                .disabled(racha.matches.isEmpty)
            }
        }
        .navigationTitle(racha.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingNewMatch) {
            NewMatchView(racha: racha) { match in
                pendingMatch = match
            }
        }
        .navigationDestination(item: $pendingMatch) { match in
            MatchScreen(match: match)
        }
    }

    private func deleteMatches(at offsets: IndexSet) {
        let ordered = racha.orderedMatches
        for index in offsets {
            context.delete(ordered[index])
        }
    }
}

/// Por que a partida encerra sozinha
///
/// Uma partida acaba quando um time chega no limite de gols ou quando o tempo
/// zera. As duas coisas são objetivas, então o app não pergunta: encerra na
/// hora, avisa o que aconteceu e volta para o racha, pronto para a próxima.
///
/// Se alguém marcou um gol errado, dá para reabrir a partida pelo botão na tela
/// de fim de jogo — por isso o aviso tem só um "OK", sem pergunta.
enum FimDePartida {
    case limiteDeGols
    case tempoEsgotado
}

/// Escolhe a tela certa para a partida, encerra sozinha quando acaba e avisa.
///
/// A detecção mora aqui, e não na LiveMatchView, porque ao encerrar a partida
/// aquela tela é substituída pela de fim de jogo — o alerta iria embora junto
/// com ela. Esta view continua na tela nos dois estados.
struct MatchScreen: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var match: Match

    @State private var fim: FimDePartida?

    /// O cronômetro é calculado a partir de uma data, então ninguém avisa
    /// quando ele chega a zero — é preciso olhar de tempos em tempos.
    private let pulso = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

    var body: some View {
        Group {
            if match.isFinished {
                MatchDetailView(match: match)
            } else {
                LiveMatchView(match: match)
            }
        }
        .onChange(of: match.isGoalLimitReached) { _, chegou in
            if chegou { encerrar(por: .limiteDeGols) }
        }
        .onReceive(pulso) { _ in
            if match.isTimeUp { encerrar(por: .tempoEsgotado) }
        }
        .alert(
            "Partida encerrada",
            isPresented: Binding(
                get: { fim != nil },
                set: { if !$0 { fim = nil } }
            ),
            presenting: fim
        ) { _ in
            Button("OK") {
                fim = nil
                dismiss()
            }
        } message: { motivo in
            Text(mensagem(para: motivo))
        }
    }

    private func encerrar(por motivo: FimDePartida) {
        guard !match.isFinished, fim == nil else { return }
        match.pauseTimer()
        match.status = .finished
        fim = motivo
    }

    private func mensagem(para motivo: FimDePartida) -> String {
        let placar = "\(match.teamName(.home)) \(match.homeScore) — \(match.awayScore) \(match.teamName(.away))"
        switch motivo {
        case .limiteDeGols:
            if let vencedor = match.capWinner {
                return "\(placar). O \(match.teamName(vencedor)) chegou aos \(match.goalLimit) gols."
            }
            return "\(placar). A partida chegou aos \(match.goalLimit) gols."
        case .tempoEsgotado:
            return "\(placar). Os \(match.lengthMinutes) minutos acabaram."
        }
    }
}

private struct MatchRow: View {
    let match: Match

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 7) {
                    TeamDot(team: match.homeTeam, size: 8)
                    Text(match.teamName(.home)).lineLimit(1)
                    Spacer(minLength: 6)
                    Text("\(match.homeScore)")
                        .font(.body.weight(.semibold).monospacedDigit())
                }
                HStack(spacing: 7) {
                    TeamDot(team: match.awayTeam, size: 8)
                    Text(match.teamName(.away)).lineLimit(1)
                    Spacer(minLength: 6)
                    Text("\(match.awayScore)")
                        .font(.body.weight(.semibold).monospacedDigit())
                }
            }

            if !match.isFinished {
                Text("AO VIVO")
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.green.opacity(0.18), in: Capsule())
                    .foregroundStyle(.green)
            }
        }
        .padding(.vertical, 2)
    }
}
