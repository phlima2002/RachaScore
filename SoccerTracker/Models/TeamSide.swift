import Foundation

/// Which of the two squads in a match a player (or a goal) belongs to.
enum TeamSide: String, Codable, CaseIterable, Identifiable {
    case home
    case away

    var id: String { rawValue }

    var opposite: TeamSide { self == .home ? .away : .home }
}
