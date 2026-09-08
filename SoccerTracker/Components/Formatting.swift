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
        formatted(Date.FormatStyle(date: date, time: time).locale(.app))
    }
}
