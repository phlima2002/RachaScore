import SwiftUI
import SwiftData

/// Rascunho de um jogador enquanto o racha ainda está sendo montado.
/// Só vira um `Player` de verdade quando a pessoa toca em "Criar".
struct DraftPlayer: Identifiable, Equatable {
    let id = UUID()
    var name: String
}

/// Rascunho de um time (mesma ideia do `DraftPlayer`).
struct DraftTeam: Identifiable {
    let id = UUID()
    var name: String
    var colorIndex: Int
    var players: [DraftPlayer] = []
}

/// Criar um racha: nome, local, regras e os times que vão jogar todas as
/// partidas da noite.
struct NewRachaView: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Racha.date, order: .reverse) private var previousRachas: [Racha]

    let ownerID: String?
    var onCreate: (Racha) -> Void

    @State private var name = ""
    @State private var venue = ""
    @State private var goalLimit = 3
    @State private var lengthMinutes = 8
    @State private var teams: [DraftTeam] = [
        DraftTeam(name: "", colorIndex: 0),
        DraftTeam(name: "", colorIndex: 1)
    ]

    /// O último racha desta conta, para oferecer "reaproveitar os times".
    private var lastRacha: Racha? {
        previousRachas.first { $0.ownerID == ownerID }
    }

    private var namedTeamCount: Int {
        teams.filter { !$0.name.trimmedText.isEmpty }.count
    }

    /// Só deixa criar com nome e pelo menos dois times com nome.
    private var canCreate: Bool {
        !name.trimmedText.isEmpty && namedTeamCount >= 2
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Racha") {
                    CampoRotulado(rotulo: String(localized: "Nome do racha"), texto: $name, exemplo: String(localized: "Racha de quinta"))
                        .textInputAutocapitalization(.sentences)
                    CampoRotulado(rotulo: String(localized: "Local (opcional)"), texto: $venue, exemplo: String(localized: "Arena Society"))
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

    // MARK: - Ações

    /// Adiciona um time vazio, já com a próxima cor da lista.
    private func addTeam() {
        teams.append(DraftTeam(name: "", colorIndex: teams.count % TeamPalette.colors.count))
    }

    /// Remove um time do rascunho.
    private func remove(_ team: DraftTeam) {
        teams.removeAll { $0.id == team.id }
    }

    /// Copia local, regras, times e jogadores do último racha para o rascunho.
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

    /// Transforma o rascunho em dados de verdade: cria o `Racha`, os `Team`
    /// e os `Player` no banco (pulando times e jogadores sem nome), depois
    /// fecha a folha e abre o racha novo.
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

// MARK: - Seção de um time no formulário

/// O bloco de um time no formulário: nome, cor e jogadores.
private struct TeamDraftSection: View {
    @Binding var team: DraftTeam
    let index: Int
    let canRemove: Bool
    let onRemove: () -> Void

    @State private var newPlayerName = ""
    @FocusState private var isAddFieldFocused: Bool

    var body: some View {
        Section {
            CampoRotulado(rotulo: String(localized: "Nome do time"), texto: $team.name, exemplo: String(localized: "Coletes"))
                .textInputAutocapitalization(.words)

            VStack(alignment: .leading, spacing: Espaco.xs) {
                RotuloDeCampo(String(localized: "Cor da camisa"))
                SeletorDeCor(selecionada: $team.colorIndex)
            }

            ForEach($team.players) { $player in
                TextField("Nome do jogador", text: $player.name)
                    .textInputAutocapitalization(.words)
            }
            .onDelete { team.players.remove(atOffsets: $0) }

            VStack(alignment: .leading, spacing: Espaco.xs) {
                RotuloDeCampo(String(localized: "Novo jogador"))
                HStack {
                    Image(systemName: "person.badge.plus")
                        .foregroundStyle(Color.textoSecundario)
                        .accessibilityHidden(true)
                    TextField("Novo jogador", text: $newPlayerName, prompt: Text("Nome e toque em Adicionar"))
                        .textInputAutocapitalization(.words)
                        .focused($isAddFieldFocused)
                        .submitLabel(.next)
                        .onSubmit(addPlayer)
                    if !newPlayerName.trimmedText.isEmpty {
                        Button(action: addPlayer) {
                            // A área de 44 pt fica dentro do botão: num botão sem
                            // borda, só o rótulo recebe o toque.
                            Text("Adicionar")
                                .frame(minWidth: areaMinimaDeToque, minHeight: areaMinimaDeToque)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.borderless)
                    }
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
                    .foregroundStyle(Color.textoSecundario)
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
    /// O texto sem espaços e quebras de linha nas pontas.
    var trimmedText: String {
        trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
