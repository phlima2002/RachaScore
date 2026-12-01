import SwiftUI

/// O placar grande no topo da tela da partida: mandante, gols, visitante e
/// uma linha de situação ("Ao vivo", "Deu o tempo", "Fim de jogo").
struct ScoreboardView: View {
    let match: Match

    /// Tamanhos do placar que crescem junto com a fonte escolhida nos Ajustes
    /// do iPhone (Tamanho do Texto). Com um número fixo, o placar ficava do
    /// mesmo tamanho mesmo com a fonte em 200%.
    @ScaledMetric(relativeTo: .largeTitle) private var tamanhoDoPlacar: CGFloat = 40
    @ScaledMetric(relativeTo: .title) private var tamanhoDoTraco: CGFloat = 26

    var body: some View {
        VStack(spacing: Espaco.m) {
            HStack(alignment: .center, spacing: Espaco.s) {
                teamColumn(.home)

                Text("\(match.homeScore)")
                    .font(.system(size: tamanhoDoPlacar, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())

                Text("–")
                    .font(.system(size: tamanhoDoTraco, weight: .light, design: .rounded))
                    .foregroundStyle(Color.textoSecundario)

                Text("\(match.awayScore)")
                    .font(.system(size: tamanhoDoPlacar, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())

                teamColumn(.away)
            }

            HStack(spacing: Espaco.s) {
                Image(systemName: status.icon)
                Text(status.text)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(status.color)
            .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Espaco.l)
        .padding(.horizontal, Espaco.m)
        // Fundo do cartão igual ao das linhas da lista. O cinza translúcido de
        // antes deixava "Ao vivo" (4,4:1) e "Acabou — … venceu" (4,1:1) abaixo
        // de 4,5:1 no modo claro; sobre este fundo eles ficam em 5,4:1 e 5,0:1.
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        // VoiceOver: lê o placar inteiro de uma vez, dizendo de quem é cada
        // número, em vez de "2", "traço", "0" soltos.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(match.teamName(.home)) \(match.homeScore), \(match.teamName(.away)) \(match.awayScore). \(status.text)")
        .animation(.snappy, value: match.homeScore)
        .animation(.snappy, value: match.awayScore)
    }

    /// Decide o ícone, o texto e a cor da linha de situação.
    private var status: (icon: String, text: String, color: Color) {
        if match.isFinished {
            return ("flag.checkered", String(localized: "Fim de jogo"), Color.textoSecundario)
        }
        if let winner = match.capWinner {
            return ("trophy.fill", String(localized: "Acabou — \(match.teamName(winner)) venceu"), Color.atencao)
        }
        if match.isGoalLimitReached {
            return ("trophy.fill", String(localized: "Chegou nos \(match.goalLimit) gols"), Color.atencao)
        }
        if match.isTimeUp {
            return ("timer", String(localized: "Deu o tempo"), Color.erro)
        }
        return ("dot.radiowaves.left.and.right", String(localized: "Ao vivo"), Color.destaque)
    }

    /// A coluna de um time: bolinha da cor e nome.
    private func teamColumn(_ side: TeamSide) -> some View {
        VStack(spacing: Espaco.xs) {
            TeamDot(team: match.team(side), size: 9)
            Text(match.teamName(side))
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
    }
}
