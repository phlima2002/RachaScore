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
        // Alinhado pela linha de base: quando o nome quebra em duas linhas
        // (fonte grande), a bolinha fica na altura da primeira, e não solta
        // no meio das duas.
        HStack(alignment: .firstTextBaseline, spacing: Espaco.s) {
            BolinhaNaLinha(color: team?.color ?? Color.secondary, font: font, size: 10)
            // Sem limite de linhas: com a fonte grande, o nome desce de linha
            // em vez de ser cortado com "…".
            Text(team?.name ?? "—")
                .font(font)
        }
    }
}

/// A bolinha do time com a altura de uma linha de texto na fonte dada.
///
/// Num `HStack(alignment: .firstTextBaseline)` ela fica centralizada na
/// primeira linha do texto ao lado, em qualquer tamanho de fonte. Por baixo
/// há um texto invisível só para dar a altura e a linha de base certas.
struct BolinhaNaLinha: View {
    let color: Color
    var font: Font = .body
    var size: CGFloat = 10

    var body: some View {
        Text(" ")
            .font(font)
            .hidden()
            .frame(width: size)
            .overlay {
                TeamColorCircle(color: color, size: size)
            }
            .accessibilityHidden(true)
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
