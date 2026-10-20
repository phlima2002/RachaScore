import SwiftUI

/// Uma linha da lista de gols: minuto, autor, selo "GC" no gol contra,
/// assistência e a cor do time que ganhou o gol.
struct GoalTimelineRow: View {
    let goal: Goal
    let match: Match

    var body: some View {
        HStack(spacing: 12) {
            Text(goal.minuteLabel)
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 42, alignment: .leading)

            Image(systemName: "soccerball")
                .foregroundStyle(goal.isOwnGoal ? Color.red : Color.primary)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(goal.scorer?.name ?? String(localized: "Desconhecido"))
                        .font(.body.weight(.medium))
                    if goal.isOwnGoal {
                        Text("GC")
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Color.red.opacity(0.18), in: Capsule())
                            .foregroundStyle(.red)
                    }
                }
                if let assister = goal.assister {
                    Text("assistência: \(assister.name)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 8)

            if let side = goal.creditedSide {
                TeamDot(team: match.team(side), size: 8)
            }
        }
    }
}
