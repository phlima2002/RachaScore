import SwiftUI

/// Shirt colours teams can be given, so they're tellable apart at a glance.
enum TeamPalette {
    static let colors: [Color] = [
        Color(red: 0.13, green: 0.65, blue: 0.35),   // green
        Color(red: 0.20, green: 0.45, blue: 0.90),   // blue
        Color(red: 0.95, green: 0.62, blue: 0.10),   // amber
        Color(red: 0.85, green: 0.25, blue: 0.25),   // red
        Color(red: 0.55, green: 0.35, blue: 0.85),   // purple
        Color(red: 0.20, green: 0.20, blue: 0.24)    // black
    ]

    static func color(_ index: Int) -> Color {
        colors[((index % colors.count) + colors.count) % colors.count]
    }
}

extension Team {
    var color: Color { TeamPalette.color(colorIndex) }
}
