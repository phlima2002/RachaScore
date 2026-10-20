import Foundation

/// Os dois lados de uma partida: mandante (`home`) e visitante (`away`).
enum TeamSide: String, Codable, CaseIterable, Identifiable {
    case home
    case away

    var id: String { rawValue }

    /// O lado adversário. Usado no gol contra, que conta para o outro time.
    var opposite: TeamSide { self == .home ? .away : .home }
}
