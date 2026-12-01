import SwiftUI
import UIKit

// MARK: - Mini Design System do RachaScore
//
// Todos os valores visuais do app saem daqui. As cores foram escolhidas para
// ter contraste mínimo de 4,5:1 (WCAG 2.0, critério 1.4.3) nos modos claro e
// escuro — os cálculos estão no documento da 2ª avaliação.

extension Color {
    /// Cria uma cor que muda sozinha entre o modo claro e o escuro.
    static func adaptavel(claro: UInt32, escuro: UInt32) -> Color {
        Color(UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? escuro : claro)
        })
    }

    /// Verde principal: botões, links e seleção.
    /// Claro #147A3D (5,41:1 com branco) · escuro #30D158 (10,39:1 com preto).
    static let destaque = adaptavel(claro: 0x147A3D, escuro: 0x30D158)

    /// Texto dentro do botão principal: branco no claro, preto no escuro.
    static let textoSobreDestaque = adaptavel(claro: 0xFFFFFF, escuro: 0x000000)

    /// Legendas, datas e rodapés. Mais escuro que o cinza padrão do iOS, que
    /// fica em ~3,4:1. Claro #636366 (5,37:1) · escuro #98989F (4,86:1).
    static let textoSecundario = adaptavel(claro: 0x636366, escuro: 0x98989F)

    /// Erros e gol contra. Claro #C62828 (5,04:1) · escuro #FF6961 (6,03:1).
    static let erro = adaptavel(claro: 0xC62828, escuro: 0xFF6961)

    /// Atenção (limite de gols atingido). Claro #B45309 (5,02:1 com branco)
    /// · escuro #FFB340 (9,54:1 sobre #1C1C1E).
    static let atencao = adaptavel(claro: 0xB45309, escuro: 0xFFB340)
}

extension UIColor {
    /// Cor a partir de um hexadecimal como 0x147A3D.
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

/// Escala de espaçamentos do grid de 4 pt.
enum Espaco {
    /// Meio-passo, só para ajustes finos (selos e linhas de texto coladas).
    static let xxs: CGFloat = 2
    static let xs: CGFloat = 4
    static let s: CGFloat = 8
    static let m: CGFloat = 12
    static let l: CGFloat = 16
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32
}

/// Área mínima de toque exigida (44 × 44 pt).
let areaMinimaDeToque: CGFloat = 44

// MARK: - Botão principal

/// O botão verde de ação principal ("Entrar", "Nova partida").
///
/// Estados: padrão, pressionado (escurece e encolhe um pouco), desativado
/// (fica apagado) e carregando (mostra um indicador no lugar do texto).
/// Usa `textoSobreDestaque` para o texto ter contraste nos dois modos.
struct BotaoPrincipalStyle: ButtonStyle {
    var carregando = false
    @Environment(\.isEnabled) private var habilitado

    func makeBody(configuration: Configuration) -> some View {
        ZStack {
            configuration.label
                .opacity(carregando ? 0 : 1)
            if carregando {
                ProgressView()
                    .tint(Color.textoSobreDestaque)
            }
        }
        .font(.body.weight(.semibold))
        .foregroundStyle(Color.textoSobreDestaque)
        // Folga em cima e embaixo: com a fonte grande o texto passa dos 50
        // pontos e encostava na borda do botão. No tamanho normal não muda
        // nada, porque o mínimo de 50 continua valendo.
        .padding(.vertical, Espaco.s)
        .frame(maxWidth: .infinity, minHeight: 50)
        .padding(.horizontal, Espaco.l)
        .background(Color.destaque, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            // Escurece ao pressionar.
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.black.opacity(configuration.isPressed ? 0.18 : 0))
        }
        .scaleEffect(configuration.isPressed ? 0.98 : 1)
        .opacity(habilitado ? 1 : 0.4)
        .animation(.snappy(duration: 0.15), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == BotaoPrincipalStyle {
    static var principal: BotaoPrincipalStyle { BotaoPrincipalStyle() }
    static func principal(carregando: Bool) -> BotaoPrincipalStyle {
        BotaoPrincipalStyle(carregando: carregando)
    }
}

// MARK: - Linha selecionável

/// Linha de lista que reage ao toque (estado pressionado), com altura mínima
/// de 44 pt. Usada na escolha do autor e da assistência do gol.
struct LinhaSelecionavelStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(minHeight: areaMinimaDeToque)
            .contentShape(Rectangle())
            .background(
                Color.primary.opacity(configuration.isPressed ? 0.08 : 0),
                in: RoundedRectangle(cornerRadius: 8, style: .continuous)
            )
    }
}

// MARK: - Seletor de cor do time

/// Escolha da cor da camisa: cada cor é um botão de 44 × 44 pt, a escolhida
/// ganha um ✓, e o VoiceOver lê o nome da cor e se ela está selecionada.
struct SeletorDeCor: View {
    @Binding var selecionada: Int

    var body: some View {
        VStack(alignment: .leading, spacing: Espaco.xs) {
            HStack(spacing: Espaco.xs) {
                ForEach(TeamPalette.colors.indices, id: \.self) { indice in
                    let escolhida = indice == selecionada
                    Button {
                        selecionada = indice
                    } label: {
                        ZStack {
                            TeamColorCircle(color: TeamPalette.colors[indice], size: 30)
                            if escolhida {
                                Image(systemName: "checkmark")
                                    .font(.footnote.weight(.bold))
                                    .foregroundStyle(.white)
                            }
                        }
                        .frame(width: areaMinimaDeToque, height: areaMinimaDeToque)
                        .overlay {
                            Circle()
                                .strokeBorder(Color.primary, lineWidth: escolhida ? 2 : 0)
                                .frame(width: 38, height: 38)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(TeamPalette.nomes[indice])
                    .accessibilityAddTraits(escolhida ? .isSelected : [])
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            // O nome da cor escolhida, por escrito. Na simulação de daltonismo,
            // azul e roxo ficam praticamente iguais (deuteranopia), assim como
            // laranja e vermelho — o nome tira a dúvida. O VoiceOver já lê o
            // nome em cada botão, por isso este texto fica escondido dele.
            Text(TeamPalette.nomes[min(max(selecionada, 0), TeamPalette.nomes.count - 1)])
                .font(.caption)
                .foregroundStyle(Color.textoSecundario)
                .accessibilityHidden(true)
        }
    }
}

// MARK: - Aviso (toast)

/// Um aviso curto que aparece no topo da tela por 2,5 segundos.
struct Aviso: Equatable {
    enum Tipo { case sucesso, erro }

    let tipo: Tipo
    let texto: String
    /// Muda a cada aviso, para dois avisos iguais seguidos aparecerem.
    let id = UUID()

    static func sucesso(_ texto: String) -> Aviso { Aviso(tipo: .sucesso, texto: texto) }
    static func erro(_ texto: String) -> Aviso { Aviso(tipo: .erro, texto: texto) }
}

private struct AvisoModifier: ViewModifier {
    @Binding var aviso: Aviso?

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if let aviso {
                    HStack(spacing: Espaco.s) {
                        Image(systemName: aviso.tipo == .sucesso ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .foregroundStyle(aviso.tipo == .sucesso ? Color.destaque : Color.erro)
                        Text(aviso.texto)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                    }
                    .padding(.horizontal, Espaco.l)
                    .padding(.vertical, Espaco.m)
                    .background(.regularMaterial, in: Capsule())
                    .shadow(color: .black.opacity(0.12), radius: 8, y: 2)
                    .padding(.top, Espaco.s)
                    .transition(.move(edge: .top).combined(with: .opacity))
                    .accessibilityElement(children: .combine)
                    .id(aviso.id)
                }
            }
            .animation(.snappy, value: aviso)
            // Vibração: sucesso ou erro.
            .sensoryFeedback(trigger: aviso) { _, novo in
                guard let novo else { return nil }
                return novo.tipo == .sucesso ? .success : .error
            }
            .task(id: aviso?.id) {
                guard let atual = aviso else { return }
                // O VoiceOver lê o aviso em voz alta.
                UIAccessibility.post(notification: .announcement, argument: atual.texto)
                try? await Task.sleep(for: .seconds(2.5))
                if aviso?.id == atual.id { aviso = nil }
            }
    }
}

extension View {
    /// Mostra um aviso de sucesso ou erro no topo desta tela.
    func aviso(_ aviso: Binding<Aviso?>) -> some View {
        modifier(AvisoModifier(aviso: aviso))
    }
}

// MARK: - Campo com rótulo

/// Campo de formulário com o rótulo sempre visível acima dele (WCAG 3.3.2).
/// O placeholder (`exemplo`) só mostra um exemplo — ele some ao digitar, por
/// isso nunca é o único rótulo do campo.
struct CampoRotulado: View {
    let rotulo: String
    @Binding var texto: String
    var exemplo: String = ""

    /// Estado "em foco": o rótulo fica verde e aparece uma barra verde à
    /// esquerda, igual aos campos do login.
    @FocusState private var emFoco: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Espaco.xs) {
            RotuloDeCampo(rotulo, emFoco: emFoco)
            TextField(rotulo, text: $texto, prompt: Text(exemplo))
                .focused($emFoco)
                .frame(minHeight: 28)
        }
        .padding(.vertical, Espaco.xs)
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(Color.destaque)
                .frame(width: 3)
                .offset(x: -Espaco.l)   // encosta na borda da linha do formulário
                .opacity(emFoco ? 1 : 0)
        }
        .animation(.snappy(duration: 0.15), value: emFoco)
    }
}

/// O texto do rótulo, no estilo usado em todos os campos.
struct RotuloDeCampo: View {
    let texto: String
    var emFoco = false
    init(_ texto: String, emFoco: Bool = false) {
        self.texto = texto
        self.emFoco = emFoco
    }

    var body: some View {
        Text(texto)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(emFoco ? Color.destaque : Color.textoSecundario)
            .accessibilityHidden(true) // o campo já anuncia o próprio rótulo
    }
}
