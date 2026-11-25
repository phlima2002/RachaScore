import SwiftUI

/// As três abas de dentro de um racha.
enum RachaTab: Hashable {
    case partidas
    case times
    case estatisticas
}

/// Um racha, organizado em abas: as partidas da noite, os times com seus
/// jogadores, e as estatísticas.
///
/// Assim o app usa dois tipos de navegação: a pilha (`NavigationStack`), que
/// leva da lista de rachas até uma partida ou um jogador, e as abas
/// (`TabView`), que trocam de assunto dentro do mesmo racha. Ao abrir uma
/// partida ou um jogador a tela empilhada cobre as abas, e o "voltar" retorna
/// para a aba em que se estava.
struct RachaDetailView: View {
    @Environment(RachaStore.self) private var loja
    let racha: Racha

    @State private var tab: RachaTab = .partidas
    @State private var showingNewMatch = false
    @State private var pendingMatch: Match?
    @State private var editandoRacha = false
    @State private var adicionandoTime = false

    var body: some View {
        TabView(selection: $tab) {
            matchesTab
                .tabItem { Label("Partidas", systemImage: "sportscourt.fill") }
                .badge(racha.liveMatch == nil ? 0 : 1)
                .tag(RachaTab.partidas)

            teamsTab
                .tabItem { Label("Times", systemImage: "person.3.fill") }
                .tag(RachaTab.times)

            statsTab
                .tabItem { Label("Estatísticas", systemImage: "chart.bar.fill") }
                .tag(RachaTab.estatisticas)
        }
        .navigationTitle(racha.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    editandoRacha = true
                } label: {
                    Label("Editar racha", systemImage: "pencil")
                }
            }
        }
        .sheet(isPresented: $editandoRacha) {
            EditRachaView(racha: racha)
        }
        .sheet(isPresented: $adicionandoTime) {
            NewTeamView(racha: racha)
        }
        .sheet(isPresented: $showingNewMatch) {
            NewMatchView(racha: racha) { match in
                pendingMatch = match
            }
        }
        .navigationDestination(item: $pendingMatch) { match in
            MatchScreen(match: match)
        }
    }

    // MARK: - Partidas

    /// Aba Partidas: informações do racha, botão de nova partida e a lista.
    private var matchesTab: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: Espaco.s) {
                    HStack(spacing: Espaco.m) {
                        Label(racha.date.appFormatted(), systemImage: "calendar")
                        if !racha.venue.isEmpty {
                            Label(racha.venue, systemImage: "mappin.and.ellipse")
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(Color.textoSecundario)

                    Label("Até \(racha.goalLimit) gols · \(racha.lengthMinutes) min", systemImage: "flag.checkered")
                        .font(.caption)
                        .foregroundStyle(Color.textoSecundario)

                    HStack(spacing: Espaco.l) {
                        ForEach(racha.orderedTeams) { team in
                            TeamBadge(team: team, font: .caption.weight(.medium))
                        }
                    }
                    .padding(.top, Espaco.xxs)
                }
                .padding(.vertical, Espaco.xs)
            }

            Section {
                // Só uma partida ao vivo por vez: enquanto houver uma rolando,
                // o botão principal leva de volta a ela, em vez de deixar
                // começar outra (o que deixaria duas partidas "AO VIVO").
                if let aoVivo = racha.liveMatch {
                    Button {
                        pendingMatch = aoVivo
                    } label: {
                        Label("Voltar à partida ao vivo", systemImage: "play.circle.fill")
                    }
                    .buttonStyle(.principal)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                } else {
                    Button {
                        showingNewMatch = true
                    } label: {
                        Label("Nova partida", systemImage: "plus.circle.fill")
                    }
                    .buttonStyle(.principal)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets())
                    .disabled(racha.teams.count < 2)
                }
            } footer: {
                if let aoVivo = racha.liveMatch {
                    Text("\(aoVivo.teamName(.home)) x \(aoVivo.teamName(.away)) ainda está rolando. Encerre essa partida para começar a próxima.")
                } else if racha.teams.count < 2 {
                    Text("Cadastre pelo menos dois times antes de começar uma partida.")
                }
            }

            Section("Partidas") {
                if racha.matches.isEmpty {
                    // Estado vazio: diz o que fazer em seguida, em vez de só
                    // avisar que não há nada.
                    VStack(spacing: Espaco.s) {
                        Image(systemName: "sportscourt")
                            .font(.largeTitle)
                            .foregroundStyle(Color.destaque)
                            .accessibilityHidden(true)
                        Text("Nenhuma partida ainda")
                            .font(.headline)
                        Text(racha.teams.count < 2
                             ? "Cadastre dois times na aba Times para poder começar."
                             : "Toque em Nova partida para começar a primeira. Os times já vêm escolhidos.")
                            .font(.subheadline)
                            .foregroundStyle(Color.textoSecundario)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Espaco.xl)
                    .accessibilityElement(children: .combine)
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
        }
    }

    // MARK: - Times

    /// Aba Times: os jogadores de cada time (com foto) e o "Editar time".
    private var teamsTab: some View {
        List {
            ForEach(racha.orderedTeams) { team in
                Section {
                    if team.players.isEmpty {
                        Text("Nenhum jogador ainda.")
                            .foregroundStyle(Color.textoSecundario)
                    } else {
                        ForEach(team.orderedPlayers) { player in
                            NavigationLink {
                                PlayerDetailView(player: player)
                            } label: {
                                PlayerRow(player: player)
                            }
                        }
                    }

                    NavigationLink {
                        TeamEditView(team: team)
                    } label: {
                        Label("Editar time", systemImage: "pencil")
                            .foregroundStyle(.tint)
                    }
                } header: {
                    HStack {
                        TeamBadge(team: team, font: .subheadline.weight(.semibold))
                            .textCase(nil)
                        Spacer()
                        Text(pluralized(team.players.count, "jogador", "jogadores"))
                    }
                }
            }

            Section {
                Button {
                    adicionandoTime = true
                } label: {
                    Label("Adicionar time", systemImage: "plus.circle")
                }
                .disabled(racha.teams.count >= 6)
            } footer: {
                Text(racha.teams.count >= 6
                     ? "São no máximo seis times por racha."
                     : "Para tirar um time do racha, abra Editar time.")
            }
        }
    }

    // MARK: - Estatísticas

    @ViewBuilder
    /// Aba Estatísticas: aviso enquanto não há partida; depois, os números.
    private var statsTab: some View {
        if racha.matches.isEmpty {
            ContentUnavailableView(
                "Sem estatísticas ainda",
                systemImage: "chart.bar",
                description: Text("Elas aparecem depois da primeira partida do racha.")
            )
        } else {
            RachaStatsView(racha: racha)
        }
    }

    /// Apaga partidas arrastando a linha para o lado (os gols vão junto, já
    /// que ficam dentro do documento da partida).
    private func deleteMatches(at offsets: IndexSet) {
        let ordered = racha.orderedMatches
        for index in offsets {
            loja.apagar(ordered[index])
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
///
/// É aqui também que a partida é salva no servidor. Em vez de cada botão
/// (começar, pausar, zerar, encerrar, reabrir) lembrar de gravar, esta tela
/// observa um resumo do que é gravado — `saveSignature` — e manda salvar
/// sempre que ele muda. Um esquecimento a menos para quem mexer no código.
struct MatchScreen: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(RachaStore.self) private var loja
    let match: Match

    @State private var fim: FimDePartida?

    var body: some View {
        Group {
            if match.isFinished {
                MatchDetailView(match: match)
            } else {
                LiveMatchView(match: match)
            }
        }
        .onChange(of: match.saveSignature) { _, _ in
            loja.salvar(match)
        }
        .onChange(of: match.isGoalLimitReached) { _, chegou in
            if chegou { encerrar(por: .limiteDeGols) }
        }
        .task {
            // O cronômetro é calculado a partir de uma data, então ninguém
            // avisa quando ele chega a zero — é preciso olhar de tempos em
            // tempos. A tarefa é cancelada sozinha quando a tela sai.
            while !Task.isCancelled {
                if match.isTimeUp { encerrar(por: .tempoEsgotado) }
                try? await Task.sleep(for: .milliseconds(500))
            }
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

    /// Encerra a partida: para o relógio, marca como encerrada e guarda o
    /// motivo, o que faz o alerta aparecer. O `guard` evita encerrar duas vezes.
    private func encerrar(por motivo: FimDePartida) {
        guard !match.isFinished, fim == nil else { return }
        match.pauseTimer()
        match.status = .finished
        fim = motivo
    }

    /// Monta o texto do alerta com o placar e o motivo do fim.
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

/// Uma linha da lista de partidas: os dois times, o placar e o selo
/// "AO VIVO" se ainda estiver rolando.
private struct MatchRow: View {
    let match: Match

    var body: some View {
        HStack(spacing: Espaco.m) {
            VStack(alignment: .leading, spacing: Espaco.xs) {
                HStack(spacing: Espaco.s) {
                    TeamDot(team: match.homeTeam, size: 8)
                    Text(match.teamName(.home)).lineLimit(1)
                    Spacer(minLength: 6)
                    Text("\(match.homeScore)")
                        .font(.body.weight(.semibold).monospacedDigit())
                }
                HStack(spacing: Espaco.s) {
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
                    .padding(.horizontal, Espaco.s)
                    .padding(.vertical, Espaco.xxs)
                    .background(Color.destaque.opacity(0.12), in: Capsule())
                    .foregroundStyle(Color.destaque)
            }
        }
        .padding(.vertical, Espaco.xxs)
    }
}
