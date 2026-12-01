import SwiftUI

/// Linha que fica na horizontal com a fonte normal e vira coluna nos tamanhos
/// de acessibilidade (AX1 a AX5).
///
/// Com o texto no máximo, um `HStack` divide a largura do iPhone entre todos
/// os itens e cada um fica tão estreito que as palavras quebram no meio
/// ("jo-gado res"). Empilhados, cada item usa a largura inteira.
struct LinhaAdaptavel<Conteudo: View>: View {
    var alinhamentoVertical: VerticalAlignment = .center
    var espacamento: CGFloat = Espaco.s
    @ViewBuilder var conteudo: Conteudo

    @Environment(\.dynamicTypeSize) private var tamanhoDoTexto

    var body: some View {
        let layout = tamanhoDoTexto.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: espacamento))
            : AnyLayout(HStackLayout(alignment: alinhamentoVertical, spacing: espacamento))
        layout { conteudo }
    }
}

/// `Spacer` que só existe na horizontal: dentro de uma `LinhaAdaptavel`
/// empilhada ele abriria um buraco entre os itens.
struct EspacadorAdaptavel: View {
    var minimo: CGFloat? = nil

    @Environment(\.dynamicTypeSize) private var tamanhoDoTexto

    var body: some View {
        if !tamanhoDoTexto.isAccessibilitySize {
            Spacer(minLength: minimo)
        }
    }
}

/// Estilo de `Label` para botões largos: ícone ao lado do texto com a fonte
/// normal e ícone em cima do texto nos tamanhos de acessibilidade, para o
/// texto ter a largura toda do botão e não quebrar no meio da palavra.
struct RotuloAdaptavel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        CorpoDoRotuloAdaptavel(configuration: configuration)
    }
}

struct CorpoDoRotuloAdaptavel: View {
    let configuration: LabelStyleConfiguration

    @Environment(\.dynamicTypeSize) private var tamanhoDoTexto

    var body: some View {
        if tamanhoDoTexto.isAccessibilitySize {
            VStack(spacing: Espaco.xs) {
                configuration.icon
                configuration.title
                    .multilineTextAlignment(.center)
            }
        } else {
            Label(configuration)
        }
    }
}

extension LabelStyle where Self == RotuloAdaptavel {
    /// Ícone ao lado com a fonte normal; ícone em cima nos tamanhos de acessibilidade.
    static var adaptavel: RotuloAdaptavel { RotuloAdaptavel() }
}
