import SwiftUI

/// O cronômetro da partida, com os botões Começar/Pausar/Retomar e Zerar.
///
/// O tempo vem do horário final guardado na partida, e não de um contador
/// que soma segundos — por isso continua certo mesmo se o app for fechado ou
/// ficar em segundo plano no meio do jogo.
struct MatchTimerView: View {
    @Bindable var match: Match

    /// O relógio cresce junto com a fonte escolhida nos Ajustes do iPhone.
    @ScaledMetric(relativeTo: .largeTitle) private var tamanhoDoRelogio: CGFloat = 42
    @Environment(\.dynamicTypeSize) private var tamanhoDoTexto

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
                .font(.system(size: tamanhoDoRelogio, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(timeUp ? Color.erro : Color.primary)
                .contentTransition(.numericText())
                // O VoiceOver leria "7:05" como horário; aqui ele diz quanto
                // tempo falta, por extenso.
                .accessibilityLabel(Self.tempoRestantePorExtenso(remaining))

            if timeUp {
                Label("Deu o tempo", systemImage: "timer")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.erro)
            } else if !match.hasTimerStarted {
                Text("Partida de \(match.lengthMinutes) minutos")
                    .font(.caption)
                    .foregroundStyle(Color.textoSecundario)
            }

            // Lado a lado com a fonte normal; um embaixo do outro nos tamanhos
            // de acessibilidade, senão "Pausar" e "Zerar" quebram no meio da
            // palavra por falta de largura.
            let disposicao = tamanhoDoTexto.isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: Espaco.m))
                : AnyLayout(HStackLayout(spacing: Espaco.m))
            disposicao {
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

    /// O tempo que falta, para o VoiceOver: 425 → "Tempo restante: 7 minutos e 5 segundos".
    static func tempoRestantePorExtenso(_ seconds: Double) -> String {
        let total = max(0, Int(seconds.rounded(.up)))
        let minutos = pluralized(total / 60, "minuto", "minutos")
        let segundos = pluralized(total % 60, "segundo", "segundos")
        if total == 0 { return String(localized: "Tempo esgotado") }
        if total < 60 { return String(localized: "Tempo restante: \(segundos)") }
        if total % 60 == 0 { return String(localized: "Tempo restante: \(minutos)") }
        return String(localized: "Tempo restante: \(minutos) e \(segundos)")
    }

    /// Formata segundos como relógio: 425 → "7:05".
    static func clock(_ seconds: Double) -> String {
        let total = max(0, Int(seconds.rounded(.up)))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
