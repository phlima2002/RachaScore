import SwiftUI
import SwiftData

/// Rename a team, change its colour, and add or remove players — for when
/// someone turns up late or leaves early.
struct TeamEditView: View {
    @Environment(\.modelContext) private var context
    @Bindable var team: Team

    @State private var newPlayerName = ""
    @FocusState private var isAddFieldFocused: Bool

    var body: some View {
        Form {
            Section("Time") {
                TextField("Nome do time", text: $team.name)
                    .textInputAutocapitalization(.words)

                HStack(spacing: 12) {
                    ForEach(Array(TeamPalette.colors.enumerated()), id: \.offset) { offset, color in
                        Circle()
                            .fill(color)
                            .frame(width: 24, height: 24)
                            .overlay {
                                Circle()
                                    .strokeBorder(Color.primary, lineWidth: team.colorIndex == offset ? 2.5 : 0)
                            }
                            .onTapGesture { team.colorIndex = offset }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }

            Section {
                ForEach(team.orderedPlayers) { player in
                    HStack {
                        Text(player.name)
                        Spacer()
                        if player.goalCount > 0 || player.assistCount > 0 {
                            Text("\(player.goalCount)G · \(player.assistCount)A")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .onDelete(perform: deletePlayers)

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
            } header: {
                HStack {
                    Text("Jogadores")
                    Spacer()
                    Text("\(team.players.count)")
                        .foregroundStyle(.secondary)
                }
            } footer: {
                Text("Apagar um jogador também apaga os gols e as assistências dele.")
            }
        }
        .navigationTitle(team.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func addPlayer() {
        let name = newPlayerName.trimmedText
        guard !name.isEmpty else { return }
        let player = Player(name: name)
        context.insert(player)
        player.team = team
        newPlayerName = ""
        isAddFieldFocused = true
    }

    private func deletePlayers(at offsets: IndexSet) {
        let ordered = team.orderedPlayers
        for index in offsets {
            let player = ordered[index]
            // No cascade to lean on here (Player has no inverse arrays), so the
            // goals pointing at this player are removed by hand.
            if let racha = team.racha {
                for goal in racha.goals(referencing: player) {
                    context.delete(goal)
                }
            }
            context.delete(player)
        }
    }
}
