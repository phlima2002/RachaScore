import Foundation

extension Locale {
    /// O app é só em português, então datas e horários também — independente
    /// do idioma configurado no aparelho.
    static let app = Locale(identifier: "pt_BR")
}

extension Date {
    /// Data/hora sempre em português.
    func appFormatted(
        date: Date.FormatStyle.DateStyle = .abbreviated,
        time: Date.FormatStyle.TimeStyle = .omitted
    ) -> String {
        // O formatador separa "24 de nov. de 2026" com espaços que não
        // quebram linha; com a fonte grande a data era cortada ("24 de nov. d…").
        // Troca por espaços normais para o texto poder descer de linha.
        formatted(Date.FormatStyle(date: date, time: time).locale(.app))
            .replacingOccurrences(of: "\u{00A0}", with: " ")
            .replacingOccurrences(of: "\u{202F}", with: " ")
    }
}
