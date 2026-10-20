import SwiftUI

/// As cores de camisa que um time pode ter, para dar para diferenciar os
/// times de relance.
enum TeamPalette {
    /// Todas com contraste mínimo de 4,5:1 com texto branco (as iniciais
    /// do avatar ficam brancas sobre a cor do time).
    static let colors: [Color] = [
        Color(UIColor(hex: 0x147A3D)),   // verde    5,41:1
        Color(UIColor(hex: 0x2563EB)),   // azul     5,17:1
        Color(UIColor(hex: 0xB45309)),   // laranja  5,02:1
        Color(UIColor(hex: 0xC62828)),   // vermelho 5,62:1
        Color(UIColor(hex: 0x7C3AED)),   // roxo     5,70:1
        Color(UIColor(hex: 0x333338))    // preto   12,56:1
    ]

    /// Nome de cada cor, lido pelo VoiceOver no seletor de cor.
    static let nomes = ["Verde", "Azul", "Laranja", "Vermelho", "Roxo", "Preto"]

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
