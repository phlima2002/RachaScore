import SwiftUI

/// Editar um time: nome, cor e jogadores — para quando alguém chega
/// atrasado ou vai embora mais cedo.
///
/// O nome e a cor são salvos enquanto se digita: os `onChange` avisam a loja,
/// que espera a pessoa parar de digitar antes de mandar para o servidor — uma
/// gravação só, em vez de uma por letra.
struct TeamEditView: View {
    @Environment(RachaStore.self) private var loja
    @Bindable var team: Team

    @State private var newPlayerName = ""
    @FocusState private var isAddFieldFocused: Bool
    /// Jogador que a pessoa pediu para apagar; abre a confirmação.
    @State private var jogadorParaApagar: Player?
    @State private var aviso: Aviso?

    var body: some View {
        Form {
            Section("Time") {
                CampoRotulado(rotulo: String(localized: "Nome do time"), texto: $team.name, exemplo: String(localized: "Coletes"))
                    .textInputAutocapitalization(.words)

                VStack(alignment: .leading, spacing: Espaco.xs) {
                    RotuloDeCampo(String(localized: "Cor da camisa"))
                    SeletorDeCor(selecionada: $team.colorIndex)
                }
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
            } header: {
                HStack {
                    Text("Jogadores")
                    Spacer()
                    Text("\(team.players.count)")
                        .foregroundStyle(Color.textoSecundario)
                }
            } footer: {
                Text("Toque num jogador para pôr a foto. Apagar um jogador também apaga os gols e as assistências dele.")
            }
        }
        .navigationTitle(team.name)
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: team.name) { _, _ in loja.salvar(team) }
        .onChange(of: team.colorIndex) { _, _ in loja.salvar(team) }
        .confirmationDialog(
            String(localized: "Apagar \(jogadorParaApagar?.name ?? "")?"),
            isPresented: Binding(
                get: { jogadorParaApagar != nil },
                set: { if !$0 { jogadorParaApagar = nil } }
            ),
            titleVisibility: .visible,
            presenting: jogadorParaApagar
        ) { player in
            Button("Apagar jogador", role: .destructive) { apagar(player) }
            Button("Cancelar", role: .cancel) { }
        } message: { player in
            if player.goalCount + player.assistCount + player.ownGoalCount > 0 {
                Text("\(resumoDeGols(gols: player.goalCount, assistencias: player.assistCount)) dele também serão apagados, e o placar das partidas muda. Isso não pode ser desfeito.")
            } else {
                Text("Isso não pode ser desfeito.")
            }
        }
        .aviso($aviso)
    }

    /// Adiciona o jogador digitado e deixa o campo pronto para o próximo.
    private func addPlayer() {
        let name = newPlayerName.trimmedText
        guard !name.isEmpty else { return }
        loja.adicionarJogador(name, em: team)
        newPlayerName = ""
        isAddFieldFocused = true
    }

    /// Apaga jogadores arrastando a linha para o lado. Primeiro pede
    /// confirmação, dizendo quantos gols e assistências vão junto.
    private func deletePlayers(at offsets: IndexSet) {
        guard let index = offsets.first else { return }
        jogadorParaApagar = team.orderedPlayers[index]
    }

    /// Apaga de fato, depois da confirmação. A loja tira o jogador do time e
    /// também os gols e as assistências dele das partidas, para o placar não
    /// ficar apontando para alguém que não existe mais.
    private func apagar(_ player: Player) {
        let nome = player.name
        loja.apagar(player, de: team)
        jogadorParaApagar = nil
        aviso = .sucesso(String(localized: "\(nome) removido"))
    }
}

/// Linha de jogador com foto, nome e o resumo de gols e assistências.
struct PlayerRow: View {
    let player: Player

    var body: some View {
        HStack(spacing: Espaco.m) {
            PlayerAvatar(player: player, size: 34)
            Text(player.name)
            Spacer()
            if player.goalCount > 0 || player.assistCount > 0 {
                Text(resumoDeGols(gols: player.goalCount, assistencias: player.assistCount))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(Color.textoSecundario)
            }
        }
    }
}
