import SwiftUI

/// As cores de camisa que um time pode ter, para dar para diferenciar os
/// times de relance.
enum TeamPalette {
    static let colors: [Color] = [
        Color(red: 0.13, green: 0.65, blue: 0.35),   // verde
        Color(red: 0.20, green: 0.45, blue: 0.90),   // azul
        Color(red: 0.95, green: 0.62, blue: 0.10),   // laranja
        Color(red: 0.85, green: 0.25, blue: 0.25),   // vermelho
        Color(red: 0.55, green: 0.35, blue: 0.85),   // roxo
        Color(red: 0.20, green: 0.20, blue: 0.24)    // preto
    ]

    /// A cor de uma posição. O cálculo com `%` evita erro se o índice
    /// passar do tamanho da lista.
    static func color(_ index: Int) -> Color {
        colors[((index % colors.count) + colors.count) % colors.count]
    }
}

/// Atalho para pegar a cor de um time direto: `team.color`.
extension Team {
    var color: Color { TeamPalette.color(colorIndex) }
}
