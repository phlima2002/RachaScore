import SwiftUI
import SwiftData

/// Starting a match inside a kickabout is just picking the two teams — the
/// squads and the rules already come from the kickabout.
struct NewMatchView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let racha: Racha
    var onCreate: (Match) -> Void

    @State private var homeTeam: Team?
    @State private var awayTeam: Team?
    @State private var goalLimit: Int
    @State private var lengthMinutes: Int

    init(racha: Racha, onCreate: @escaping (Match) -> Void) {
        self.racha = racha
        self.onCreate = onCreate
        _goalLimit = State(initialValue: racha.goalLimit)
        _lengthMinutes = State(initialValue: racha.lengthMinutes)
    }

    private var canStart: Bool {
        guard let homeTeam, let awayTeam else { return false }
        return homeTeam.id != awayTeam.id
    }

    var body: some View {
        NavigationStack {
            Form {
                teamSection(title: String(localized: "Mandante"), selection: $homeTeam, other: awayTeam)
                teamSection(title: String(localized: "Visitante"), selection: $awayTeam, other: homeTeam)

                Section {
                    Picker("Gols", selection: $goalLimit) {
                        Text("2 gols").tag(2)
                        Text("3 gols").tag(3)
                    }
                    .pickerStyle(.segmented)

                    Picker("Minutos", selection: $lengthMinutes) {
                        ForEach([7, 8, 9, 10], id: \.self) { minutes in
                            Text("\(minutes) min").tag(minutes)
                        }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Esta partida termina em")
                } footer: {
                    Text("Já vem preenchido com as regras do racha.")
                }
            }
            .navigationTitle("Nova partida")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Começar") { start() }
                        .disabled(!canStart)
                }
            }
            .onAppear(perform: preselectTeams)
        }
    }

    private func teamSection(title: String, selection: Binding<Team?>, other: Team?) -> some View {
        Section(title) {
            ForEach(racha.orderedTeams) { team in
                Button {
                    selection.wrappedValue = team
                } label: {
                    HStack {
                        TeamBadge(team: team)
                            .foregroundStyle(.primary)
                        Spacer()
                        if team.players.isEmpty {
                            Text("sem jogadores")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        if selection.wrappedValue?.id == team.id {
                            Image(systemName: "checkmark")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(.tint)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(other?.id == team.id)
                .opacity(other?.id == team.id ? 0.35 : 1)
            }
        }
    }

    private func preselectTeams() {
        guard homeTeam == nil, awayTeam == nil else { return }
        let teams = racha.orderedTeams
        homeTeam = teams.first
        awayTeam = teams.dropFirst().first
    }

    private func start() {
        guard let homeTeam, let awayTeam else { return }
        let match = Match(
            homeTeam: homeTeam,
            awayTeam: awayTeam,
            goalLimit: goalLimit,
            lengthMinutes: lengthMinutes
        )
        context.insert(match)
        match.racha = racha
        onCreate(match)
        dismiss()
    }
}
