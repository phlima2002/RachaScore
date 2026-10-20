import SwiftUI
import SwiftData

/// Editar um time: nome, cor e jogadores — para quando alguém chega
/// atrasado ou vai embora mais cedo.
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
                        TeamColorCircle(color: color, size: 24)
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
                    NavigationLink {
                        PlayerDetailView(player: player)
                    } label: {
                        PlayerRow(player: player)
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
                Text("Toque num jogador para pôr a foto. Apagar um jogador também apaga os gols e as assistências dele.")
            }
        }
        .navigationTitle(team.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Adiciona o jogador digitado e deixa o campo pronto para o próximo.
    private func addPlayer() {
        let name = newPlayerName.trimmedText
        guard !name.isEmpty else { return }
        let player = Player(name: name)
        context.insert(player)
        player.team = team
        newPlayerName = ""
        isAddFieldFocused = true
    }

    /// Apaga jogadores arrastando a linha para o lado.
    private func deletePlayers(at offsets: IndexSet) {
        let ordered = team.orderedPlayers
        for index in offsets {
            let player = ordered[index]
            // Aqui não há cascata automática (o jogador não guarda os
            // próprios gols), então os gols dele são apagados à mão.
            if let racha = team.racha {
                for goal in racha.goals(referencing: player) {
                    context.delete(goal)
                }
            }
            context.delete(player)
        }
    }
}

/// Linha de jogador com foto, nome e o resumo de gols e assistências.
struct PlayerRow: View {
    let player: Player

    var body: some View {
        HStack(spacing: 12) {
            PlayerAvatar(player: player, size: 34)
            Text(player.name)
            Spacer()
            if player.goalCount > 0 || player.assistCount > 0 {
                Text("\(player.goalCount)G · \(player.assistCount)A")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }
}
