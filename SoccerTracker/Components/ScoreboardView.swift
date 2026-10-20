import SwiftUI

/// O placar grande no topo da tela da partida: mandante, gols, visitante e
/// uma linha de situação ("Ao vivo", "Deu o tempo", "Fim de jogo").
struct ScoreboardView: View {
    let match: Match

    var body: some View {
        VStack(spacing: 12) {
            HStack(alignment: .center, spacing: 8) {
                teamColumn(.home)

                Text("\(match.homeScore)")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())

                Text("–")
                    .font(.system(size: 26, weight: .light, design: .rounded))
                    .foregroundStyle(.secondary)

                Text("\(match.awayScore)")
                    .font(.system(size: 40, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())

                teamColumn(.away)
            }

            HStack(spacing: 6) {
                Image(systemName: status.icon)
                Text(status.text)
            }
            .font(.caption.weight(.semibold))
            .foregroundStyle(status.color)
            .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
        .padding(.horizontal, 10)
        .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .animation(.snappy, value: match.homeScore)
        .animation(.snappy, value: match.awayScore)
    }

    /// Decide o ícone, o texto e a cor da linha de situação.
    private var status: (icon: String, text: String, color: Color) {
        if match.isFinished {
            return ("flag.checkered", String(localized: "Fim de jogo"), .secondary)
        }
        if let winner = match.capWinner {
            return ("trophy.fill", String(localized: "Acabou — \(match.teamName(winner)) venceu"), .orange)
        }
        if match.isGoalLimitReached {
            return ("trophy.fill", String(localized: "Chegou nos \(match.goalLimit) gols"), .orange)
        }
        if match.isTimeUp {
            return ("timer", String(localized: "Deu o tempo"), .red)
        }
        return ("dot.radiowaves.left.and.right", String(localized: "Ao vivo"), .green)
    }

    /// A coluna de um time: bolinha da cor e nome.
    private func teamColumn(_ side: TeamSide) -> some View {
        VStack(spacing: 5) {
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
