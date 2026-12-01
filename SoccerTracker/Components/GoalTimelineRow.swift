import SwiftUI

/// Uma linha da lista de gols: minuto, autor, selo "Gol contra",
/// assistência e a cor do time que ganhou o gol.
struct GoalTimelineRow: View {
    let goal: Goal
    let match: Match

    /// Largura da coluna do minuto, que cresce com a fonte (com 42 fixos,
    /// "12'" era cortado nos tamanhos grandes).
    @ScaledMetric(relativeTo: .subheadline) private var larguraDoMinuto: CGFloat = 42

    @Environment(\.dynamicTypeSize) private var tamanhoDoTexto

    var body: some View {
        // Com o texto no máximo, minuto, bola, nome e time não cabem lado a
        // lado (o nome quebrava letra por letra): a linha vira coluna.
        LinhaAdaptavel(espacamento: Espaco.m) {
            HStack(spacing: Espaco.m) {
                Text(goal.minuteLabel)
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(Color.textoSecundario)
                    .frame(width: tamanhoDoTexto.isAccessibilitySize ? nil : larguraDoMinuto, alignment: .leading)

                Image(systemName: "soccerball")
                    .foregroundStyle(goal.isOwnGoal ? Color.erro : Color.primary)
            }

            VStack(alignment: .leading, spacing: Espaco.xxs) {
                LinhaAdaptavel(espacamento: Espaco.s) {
                    Text(goal.scorer?.name ?? String(localized: "Desconhecido"))
                        .font(.body.weight(.medium))
                    if goal.isOwnGoal {
                        Text("Gol contra")
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, Espaco.xs)
                            .padding(.vertical, Espaco.xxs)
                            .background(Color.erro.opacity(0.12), in: Capsule())
                            .foregroundStyle(Color.erro)
                    }
                }
                if let assister = goal.assister {
                    Text("assistência: \(assister.name)")
                        .font(.caption)
                        .foregroundStyle(Color.textoSecundario)
                }
            }

            EspacadorAdaptavel(minimo: 8)

            // O time que ganhou o gol aparece com o nome, não só com a
            // bolinha da cor: a cor sozinha não diz nada para quem é daltônico
            // ou usa o VoiceOver (WCAG 1.4.1).
            if let side = goal.creditedSide {
                TeamBadge(team: match.team(side), font: .caption)
                    .foregroundStyle(Color.textoSecundario)
            }
        }
        // VoiceOver: uma frase só para o gol inteiro.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(descricao)
    }

    /// "Minuto 12. Gol de Bia, para o Coletes. Assistência de Rafa."
    private var descricao: String {
        let autor = goal.scorer?.name ?? String(localized: "Desconhecido")
        var partes: [String] = []
        if goal.minute > 0 {
            partes.append(String(localized: "Minuto \(goal.minute)."))
        }
        let tipo = goal.isOwnGoal ? String(localized: "Gol contra de \(autor)") : String(localized: "Gol de \(autor)")
        if let side = goal.creditedSide {
            partes.append(String(localized: "\(tipo), para o \(match.teamName(side))."))
        } else {
            partes.append("\(tipo).")
        }
        if let assister = goal.assister {
            partes.append(String(localized: "Assistência de \(assister.name)."))
        }
        return partes.joined(separator: " ")
    }
}
