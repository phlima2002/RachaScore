import SwiftUI
import SwiftData

struct DraftPlayer: Identifiable, Equatable {
    let id = UUID()
    var name: String
}

struct DraftTeam: Identifiable {
    let id = UUID()
    var name: String
    var colorIndex: Int
    var players: [DraftPlayer] = []
}

/// Set up a kickabout: name it, choose the rules, and build the teams that will
/// play every match of the night.
struct NewRachaView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Racha.date, order: .reverse) private var previousRachas: [Racha]

    let ownerID: UUID?
    var onCreate: (Racha) -> Void

    @State private var name = ""
    @State private var venue = ""
    @State private var goalLimit = 3
    @State private var lengthMinutes = 8
    @State private var teams: [DraftTeam] = [
        DraftTeam(name: "", colorIndex: 0),
        DraftTeam(name: "", colorIndex: 1)
    ]

    private var lastRacha: Racha? {
        previousRachas.first { $0.ownerID == ownerID }
    }

    private var namedTeamCount: Int {
        teams.filter { !$0.name.trimmedText.isEmpty }.count
    }

    private var canCreate: Bool {
        !name.trimmedText.isEmpty && namedTeamCount >= 2
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Racha") {
                    TextField("Nome (ex: Racha de quinta)", text: $name)
                        .textInputAutocapitalization(.sentences)
                    TextField("Local (opcional)", text: $venue)
                        .textInputAutocapitalization(.words)
                }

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
                    Text("Toda partida termina em")
                } footer: {
                    Text("O que vier primeiro. Dá para mudar em uma partida específica depois.")
                }

                if let lastRacha, !lastRacha.teams.isEmpty {
                    Section {
                        Button {
                            reuseTeams(from: lastRacha)
                        } label: {
                            Label("Reaproveitar os times do último racha", systemImage: "arrow.uturn.backward.circle")
                        }
                    } footer: {
                        Text("\(lastRacha.name) — \(lastRacha.teams.count) times, \(lastRacha.allPlayers.count) jogadores")
                    }
                }

                ForEach($teams) { $team in
                    TeamDraftSection(
                        team: $team,
                        index: teams.firstIndex(where: { $0.id == team.id }) ?? 0,
                        canRemove: teams.count > 2,
                        onRemove: { remove(team) }
                    )
                }

                Section {
                    Button {
                        addTeam()
                    } label: {
                        Label("Adicionar time", systemImage: "plus.circle")
                    }
                    .disabled(teams.count >= 6)
                }
            }
            .navigationTitle("Novo racha")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Criar") { create() }
                        .disabled(!canCreate)
                }
            }
        }
    }

    // MARK: - Actions

    private func addTeam() {
        teams.append(DraftTeam(name: "", colorIndex: teams.count % TeamPalette.colors.count))
    }

    private func remove(_ team: DraftTeam) {
        teams.removeAll { $0.id == team.id }
    }

    private func reuseTeams(from racha: Racha) {
        venue = racha.venue
        goalLimit = racha.goalLimit
        lengthMinutes = racha.lengthMinutes
        teams = racha.orderedTeams.map { team in
            DraftTeam(
                name: team.name,
                colorIndex: team.colorIndex,
                players: team.orderedPlayers.map { DraftPlayer(name: $0.name) }
            )
        }
    }

    private func create() {
        let racha = Racha(
            name: name.trimmedText,
            ownerID: ownerID,
            venue: venue.trimmedText,
            goalLimit: goalLimit,
            lengthMinutes: lengthMinutes
        )
        context.insert(racha)

        for draft in teams where !draft.name.trimmedText.isEmpty {
            let team = Team(name: draft.name.trimmedText, colorIndex: draft.colorIndex)
            context.insert(team)
            team.racha = racha

            for draftPlayer in draft.players where !draftPlayer.name.trimmedText.isEmpty {
                let player = Player(name: draftPlayer.name.trimmedText)
                context.insert(player)
                player.team = team
            }
        }

        onCreate(racha)
        dismiss()
    }
}

// MARK: - One team's section in the setup form

private struct TeamDraftSection: View {
    @Binding var team: DraftTeam
    let index: Int
    let canRemove: Bool
    let onRemove: () -> Void

    @State private var newPlayerName = ""
    @FocusState private var isAddFieldFocused: Bool

    var body: some View {
        Section {
            HStack(spacing: 10) {
                Circle()
                    .fill(TeamPalette.color(team.colorIndex))
                    .frame(width: 16, height: 16)
                TextField("Nome do time", text: $team.name)
                    .textInputAutocapitalization(.words)
            }

            HStack(spacing: 12) {
                ForEach(Array(TeamPalette.colors.enumerated()), id: \.offset) { offset, color in
                    Circle()
                        .fill(color)
                        .frame(width: 22, height: 22)
                        .overlay {
                            Circle()
                                .strokeBorder(Color.primary, lineWidth: team.colorIndex == offset ? 2.5 : 0)
                        }
                        .onTapGesture { team.colorIndex = offset }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            ForEach($team.players) { $player in
                TextField("Nome do jogador", text: $player.name)
                    .textInputAutocapitalization(.words)
            }
            .onDelete { team.players.remove(atOffsets: $0) }

            HStack {
                Image(systemName: "person.badge.plus")
                    .foregroundStyle(.secondary)
                TextField("Adicionar jogador", text: $newPlayerName)
                    .textInputAutocapitalization(.words)
                    .focused($isAddFieldFocused)
                    .submitLabel(.next)
                    .onSubmit(addPlayer)
                if !newPlayerName.trimmedText.isEmpty {
                    Button("Adicionar", action: addPlayer)
                        .buttonStyle(.borderless)
                }
            }

            if canRemove {
                Button(role: .destructive, action: onRemove) {
                    Label("Remover time", systemImage: "trash")
                }
            }
        } header: {
            HStack {
                Text(team.name.trimmedText.isEmpty ? String(localized: "Time \(index + 1)") : team.name)
                Spacer()
                Text("\(team.players.count)")
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func addPlayer() {
        let name = newPlayerName.trimmedText
        guard !name.isEmpty else { return }
        team.players.append(DraftPlayer(name: name))
        newPlayerName = ""
        isAddFieldFocused = true
    }
}

extension String {
    var trimmedText: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
