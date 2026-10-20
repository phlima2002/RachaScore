import SwiftUI

/// O cronômetro da partida, com os botões Começar/Pausar/Retomar e Zerar.
///
/// O tempo vem do horário final guardado na partida, e não de um contador
/// que soma segundos — por isso continua certo mesmo se o app for fechado ou
/// ficar em segundo plano no meio do jogo.
struct MatchTimerView: View {
    @Bindable var match: Match

    var body: some View {
        // Só redesenha a tela a cada meio segundo enquanto o relógio está
        // rodando; parado, não gasta bateria à toa.
        if match.isTimerRunning {
            TimelineView(.periodic(from: .now, by: 0.5)) { _ in
                panel
            }
        } else {
            panel
        }
    }

    /// O mostrador com o tempo e os botões.
    private var panel: some View {
        let remaining = match.remainingSeconds
        let timeUp = match.isTimeUp

        return VStack(spacing: Espaco.m) {
            Text(Self.clock(remaining))
                .font(.system(size: 42, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(timeUp ? Color.erro : Color.primary)
                .contentTransition(.numericText())

            if timeUp {
                Label("Deu o tempo", systemImage: "timer")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.erro)
            } else if !match.hasTimerStarted {
                Text("Partida de \(match.lengthMinutes) minutos")
                    .font(.caption)
                    .foregroundStyle(Color.textoSecundario)
            }

            HStack(spacing: Espaco.m) {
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
                .buttonStyle(.principal)
                .disabled(timeUp)

                Button {
                    match.resetTimer()
                } label: {
                    Label("Zerar", systemImage: "arrow.counterclockwise")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .disabled(!match.hasTimerStarted)
            }
        }
        .animation(.snappy, value: match.isTimerRunning)
    }

    /// O texto do botão principal muda conforme o estado do relógio.
    private var startButtonTitle: String {
        if match.isTimerRunning { return String(localized: "Pausar") }
        return match.hasTimerStarted ? String(localized: "Retomar") : String(localized: "Começar")
    }

    /// Formata segundos como relógio: 425 → "7:05".
    static func clock(_ seconds: Double) -> String {
        let total = max(0, Int(seconds.rounded(.up)))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
