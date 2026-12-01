import SwiftUI

/// Estatísticas do racha: resumo, destaques, classificação dos times,
/// artilharia e assistências. Os cálculos ficam em `RachaStats.swift`; esta
/// tela só mostra.
struct RachaStatsView: View {
    @Bindable var racha: Racha

    @Environment(\.dynamicTypeSize) private var tamanhoDoTexto
    /// Larguras que crescem com a fonte (com números fixos, "Pts" e "+10"
    /// eram cortados nos tamanhos grandes).
    @ScaledMetric(relativeTo: .subheadline) private var larguraDaColuna: CGFloat = 30
    @ScaledMetric(relativeTo: .caption) private var larguraDaPosicao: CGFloat = 18

    var body: some View {
        List {
            summarySection
            highlightsSection
            teamTableSection
            scorersSection
            assistersSection
        }
    }

    // MARK: - Resumo

    private var summarySection: some View {
        Section {
            // Os três números um embaixo do outro nos tamanhos de acessibilidade.
            LinhaAdaptavel {
                statTile(value: "\(racha.playedMatches.count)", label: String(localized: "Partidas"))
                Divider()
                statTile(value: "\(racha.totalGoals)", label: String(localized: "Gols"))
                Divider()
                statTile(value: "\(racha.allPlayers.count)", label: String(localized: "Jogadores"))
            }
            .padding(.vertical, Espaco.xs)
        }
    }

    /// Um número grande com legenda embaixo (ex.: "4 / Gols").
    private func statTile(value: String, label: String) -> some View {
        VStack(spacing: Espaco.xs) {
            Text(value)
                .font(.title2.weight(.bold).monospacedDigit())
            Text(label)
                .font(.caption)
                .foregroundStyle(Color.textoSecundario)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: - Destaques

    @ViewBuilder
    private var highlightsSection: some View {
        let scorer = racha.topScorer
        let assister = racha.topAssister
        let team = racha.mostWinningTeam

        if scorer != nil || assister != nil || team != nil {
            Section("Destaques") {
                if let scorer {
                    highlightRow(
                        icon: "soccerball",
                        tint: .green,
                        title: String(localized: "Artilheiro"),
                        name: scorer.player.name,
                        detail: pluralized(scorer.goals, "gol", "gols")
                    )
                }
                if let assister {
                    highlightRow(
                        icon: "hand.point.up.left.fill",
                        tint: .blue,
                        title: String(localized: "Mais assistências"),
                        name: assister.player.name,
                        detail: pluralized(assister.assists, "assistência", "assistências")
                    )
                }
                if let team {
                    highlightRow(
                        icon: "trophy.fill",
                        tint: .orange,
                        title: String(localized: "Melhor time"),
                        name: team.team.name,
                        detail: pluralized(team.won, "vitória", "vitórias")
                    )
                }
            }
        }
    }

    /// Uma linha de destaque: ícone, título ("Artilheiro"), nome e número.
    private func highlightRow(icon: String, tint: Color, title: String, name: String, detail: String) -> some View {
        HStack(spacing: Espaco.m) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(tint)
                .frame(width: 26)
            VStack(alignment: .leading, spacing: Espaco.xxs) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(Color.textoSecundario)
                Text(name)
                    .font(.body.weight(.semibold))
            }
            Spacer(minLength: 8)
            Text(detail)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(Color.textoSecundario)
        }
        .padding(.vertical, Espaco.xxs)
    }

    // MARK: - Classificação

    private var teamTableSection: some View {
        Section {
            // Nos tamanhos de acessibilidade as sete colunas não cabem na
            // largura do iPhone; cada time vira um bloco com tudo por extenso.
            if tamanhoDoTexto.isAccessibilitySize {
                ForEach(racha.teamStandings) { standing in
                    VStack(alignment: .leading, spacing: Espaco.xs) {
                        TeamBadge(team: standing.team, font: .headline)
                        Text(descricao(de: standing))
                            .font(.subheadline)
                            .foregroundStyle(Color.textoSecundario)
                    }
                    .padding(.vertical, Espaco.xxs)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(standing.team.name): \(descricao(de: standing))")
                }
            } else {
                tabelaDeClassificacao
            }
        } header: {
            Text("Classificação")
        } footer: {
            if tamanhoDoTexto.isAccessibilitySize {
                Text("3 pontos por vitória, 1 por empate. Só contam as partidas encerradas.")
            } else {
                // Legenda das siglas da tabela, para ninguém precisar adivinhar.
                Text("J jogos · V vitórias · E empates · D derrotas · SG saldo de gols · Pts pontos. 3 pontos por vitória, 1 por empate. Só contam as partidas encerradas.")
            }
        }
    }

    /// A tabela com as siglas, para a fonte de tamanho normal.
    @ViewBuilder
    private var tabelaDeClassificacao: some View {
        HStack(spacing: 0) {
            Text("Time")
                .frame(maxWidth: .infinity, alignment: .leading)
            Group {
                Text("J")
                Text("V")
                Text("E")
                Text("D")
                Text("SG")
                Text("Pts")
            }
            .frame(width: larguraDaColuna)
        }
        .font(.caption2.weight(.semibold))
        .foregroundStyle(Color.textoSecundario)
        // As siglas não ajudam no VoiceOver: cada linha já é lida por extenso.
        .accessibilityHidden(true)

        ForEach(racha.teamStandings) { standing in
            HStack(spacing: 0) {
                TeamBadge(team: standing.team, font: .subheadline)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Group {
                    Text("\(standing.played)")
                    Text("\(standing.won)")
                    Text("\(standing.drawn)")
                    Text("\(standing.lost)")
                    Text(standing.goalDifference > 0 ? "+\(standing.goalDifference)" : "\(standing.goalDifference)")
                    Text("\(standing.points)")
                        .fontWeight(.semibold)
                }
                .font(.subheadline.monospacedDigit())
                .frame(width: larguraDaColuna)
            }
            // VoiceOver: lê a linha inteira por extenso, sem as siglas.
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(standing.team.name): \(descricao(de: standing))")
        }
    }

    /// A linha da classificação por extenso, sem siglas: usada pelo VoiceOver
    /// e pelo bloco dos tamanhos de acessibilidade.
    private func descricao(de standing: TeamStanding) -> String {
        "\(pluralized(standing.played, "jogo", "jogos")), \(pluralized(standing.won, "vitória", "vitórias")), \(pluralized(standing.drawn, "empate", "empates")), \(pluralized(standing.lost, "derrota", "derrotas")), saldo \(standing.goalDifference), \(pluralized(standing.points, "ponto", "pontos"))"
    }

    // MARK: - Listas de jogadores

    private var scorersSection: some View {
        Section("Artilharia") {
            if racha.scorers.isEmpty {
                Text("Nenhum gol ainda.")
                    .foregroundStyle(Color.textoSecundario)
            } else {
                ForEach(Array(racha.scorers.enumerated()), id: \.element.id) { index, standing in
                    playerRow(rank: index + 1, standing: standing, value: "\(standing.goals)")
                }
            }
        }
    }

    @ViewBuilder
    private var assistersSection: some View {
        if !racha.assisters.isEmpty {
            Section("Mais assistências") {
                ForEach(Array(racha.assisters.enumerated()), id: \.element.id) { index, standing in
                    playerRow(rank: index + 1, standing: standing, value: "\(standing.assists)")
                }
            }
        }
    }

    /// Uma linha de ranking: posição, foto, nome, time e o número.
    private func playerRow(rank: Int, standing: PlayerStanding, value: String) -> some View {
        HStack(spacing: Espaco.m) {
            Text("\(rank)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(Color.textoSecundario)
                .frame(width: larguraDaPosicao, alignment: .trailing)

            PlayerAvatar(player: standing.player, size: 32)

            VStack(alignment: .leading, spacing: Espaco.xxs) {
                Text(standing.player.name)
                HStack(alignment: .firstTextBaseline, spacing: Espaco.xs) {
                    BolinhaNaLinha(color: standing.player.team?.color ?? Color.secondary, font: .caption, size: 7)
                    Text(standing.teamName)
                        .font(.caption)
                        .foregroundStyle(Color.textoSecundario)
                }
            }

            Spacer(minLength: 8)

            Text(value)
                .font(.body.weight(.semibold).monospacedDigit())
        }
        .padding(.vertical, Espaco.xxs)
    }
}
