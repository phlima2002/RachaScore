import SwiftUI

/// Uma linha da lista de gols: minuto, autor, selo "Gol contra",
/// assistência e a cor do time que ganhou o gol.
struct GoalTimelineRow: View {
    let goal: Goal
    let match: Match

    var body: some View {
        HStack(spacing: Espaco.m) {
            Text(goal.minuteLabel)
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(Color.textoSecundario)
                .frame(width: 42, alignment: .leading)

            Image(systemName: "soccerball")
                .foregroundStyle(goal.isOwnGoal ? Color.erro : Color.primary)

            VStack(alignment: .leading, spacing: Espaco.xxs) {
                HStack(spacing: Espaco.s) {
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

            Spacer(minLength: 8)

            if let side = goal.creditedSide {
                TeamDot(team: match.team(side), size: 8)
            }
        }
    }
}
