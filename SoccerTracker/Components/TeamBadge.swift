import SwiftUI

/// Bolinha com a cor da camisa do time.
///
/// Leva um contorno bem fino: sem ele, o time de camisa preta some no fundo
/// escuro quando o iPhone está no modo escuro.
struct TeamColorCircle: View {
    let color: Color
    var size: CGFloat = 10

    var body: some View {
        Circle()
            .fill(color)
            .overlay {
                Circle().strokeBorder(Color.primary.opacity(0.25), lineWidth: size > 14 ? 1 : 0.75)
            }
            .frame(width: size, height: size)
    }
}

/// Bolinha da cor do time mais o nome — usada em todo lugar que lista times.
struct TeamBadge: View {
    let team: Team?
    var font: Font = .body

    var body: some View {
        HStack(spacing: Espaco.s) {
            TeamColorCircle(color: team?.color ?? Color.secondary, size: 10)
            Text(team?.name ?? "—")
                .font(font)
                .lineLimit(1)
        }
    }
}

/// Só a bolinha, para linhas com pouco espaço.
struct TeamDot: View {
    let team: Team?
    var size: CGFloat = 10

    var body: some View {
        TeamColorCircle(color: team?.color ?? Color.secondary, size: size)
    }
}
