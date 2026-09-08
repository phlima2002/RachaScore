import SwiftUI

/// Countdown clock for the match length, with start / pause / reset.
///
/// The countdown is derived from a stored end date rather than a ticking
/// counter, so it stays correct if the app is backgrounded or relaunched
/// mid-match.
struct MatchTimerView: View {
    @Bindable var match: Match

    var body: some View {
        // Only drive a repainting timeline while the clock is actually running.
        if match.isTimerRunning {
            TimelineView(.periodic(from: .now, by: 0.5)) { _ in
                panel
            }
        } else {
            panel
        }
    }

    private var panel: some View {
        let remaining = match.remainingSeconds
        let timeUp = match.isTimeUp

        return VStack(spacing: 10) {
            Text(Self.clock(remaining))
                .font(.system(size: 42, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(timeUp ? Color.red : Color.primary)
                .contentTransition(.numericText())

            if timeUp {
                Label("Deu o tempo", systemImage: "timer")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.red)
            } else if !match.hasTimerStarted {
                Text("Partida de \(match.lengthMinutes) minutos")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 10) {
                Button {
                    if match.isTimerRunning {
                        match.pauseTimer()
                    } else {
                        match.startTimer()
                    }
                } label: {
                    Label(startButtonTitle, systemImage: match.isTimerRunning ? "pause.fill" : "play.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(timeUp)

                Button {
                    match.resetTimer()
                } label: {
                    Label("Zerar", systemImage: "arrow.counterclockwise")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(!match.hasTimerStarted)
            }
        }
        .animation(.snappy, value: match.isTimerRunning)
    }

    private var startButtonTitle: String {
        if match.isTimerRunning { return String(localized: "Pausar") }
        return match.hasTimerStarted ? String(localized: "Retomar") : String(localized: "Começar")
    }

    static func clock(_ seconds: Double) -> String {
        let total = max(0, Int(seconds.rounded(.up)))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
