import SwiftUI
import SwiftData

/// The match while it's being played: countdown, manual score, goal log.
///
/// Finishing on the goal cap or on the clock is handled by `MatchScreen`; the
/// button here is only for ending a match early.
struct LiveMatchView: View {
    @Environment(\.modelContext) private var context
    @Bindable var match: Match

    @State private var goalEntrySide: TeamSide?
    @State private var confirmingFinish = false

    var body: some View {
        List {
            Section {
                ScoreboardView(match: match)
                    .listRowInsets(EdgeInsets(top: 8, leading: 8, bottom: 8, trailing: 8))
                    .listRowBackground(Color.clear)
            }

            Section {
                MatchTimerView(match: match)
                    .listRowInsets(EdgeInsets(top: 14, leading: 16, bottom: 14, trailing: 16))
            }

            Section {
                HStack(spacing: 12) {
                    goalButton(for: .home)
                    goalButton(for: .away)
                }
                .listRowInsets(EdgeInsets(top: 10, leading: 12, bottom: 10, trailing: 12))

                if let last = match.timeline.last {
                    Button(role: .destructive) {
                        context.delete(last)
                    } label: {
                        Label("Desfazer último gol (\(last.scorer?.name ?? "desconhecido"))",
                              systemImage: "arrow.uturn.backward")
                    }
                }
            }

            Section("Gols") {
                if match.goals.isEmpty {
                    Text("Nenhum gol ainda.")
                        .foregroundStyle(.secondary)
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
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .listRowBackground(Color.clear)
            }
        }
        .navigationTitle("\(match.teamName(.home)) x \(match.teamName(.away))")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $goalEntrySide) { side in
            GoalEntrySheet(match: match, side: side)
        }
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

    // MARK: - Pieces

    private func goalButton(for side: TeamSide) -> some View {
        Button {
            goalEntrySide = side
        } label: {
            VStack(spacing: 4) {
                Image(systemName: "soccerball")
                    .font(.title3)
                Text("Gol")
                    .font(.subheadline.weight(.semibold))
                HStack(spacing: 5) {
                    TeamDot(team: match.team(side), size: 7)
                    Text(match.teamName(side))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
        }
        .buttonStyle(.bordered)
        .disabled(match.squad(side).isEmpty)
    }

    private func squadSection(_ side: TeamSide) -> some View {
        Section {
            let squad = match.squad(side)
            if squad.isEmpty {
                Text("Esse time não tem jogadores.")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(squad) { player in
                    HStack {
                        Text(player.name)
                        Spacer()
                        let goals = player.goals(in: match)
                        let assists = player.assists(in: match)
                        if goals > 0 || assists > 0 {
                            Text("\(goals)G · \(assists)A")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        } header: {
            TeamBadge(team: match.team(side), font: .footnote)
        }
    }

    // MARK: - Actions

    private func deleteGoals(at offsets: IndexSet) {
        let ordered = match.timeline
        for index in offsets {
            context.delete(ordered[index])
        }
    }
}
