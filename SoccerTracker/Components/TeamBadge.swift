import SwiftUI

/// A coloured dot plus the team's name, used anywhere a team is listed.
struct TeamBadge: View {
    let team: Team?
    var font: Font = .body

    var body: some View {
        HStack(spacing: 7) {
            Circle()
                .fill(team?.color ?? Color.secondary)
                .frame(width: 10, height: 10)
            Text(team?.name ?? "—")
                .font(font)
                .lineLimit(1)
        }
    }
}

/// Just the dot, for tight rows.
struct TeamDot: View {
    let team: Team?
    var size: CGFloat = 10

    var body: some View {
        Circle()
            .fill(team?.color ?? Color.secondary)
            .frame(width: size, height: size)
    }
}
