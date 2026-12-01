import SwiftUI

/// Coloca os itens lado a lado e, quando não cabem mais, quebra para a linha
/// de baixo — como palavras num parágrafo.
///
/// Usado onde aparecem vários times em sequência (o resumo do racha). Com a
/// fonte grande do iOS, ou com seis times de nome comprido, os nomes descem de
/// linha em vez de serem cortados com "…".
struct FluxoDeItens: Layout {
    var espacamento: CGFloat = Espaco.l
    var espacamentoEntreLinhas: CGFloat = Espaco.xs

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let largura = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var alturaDaLinha: CGFloat = 0
        var maiorLargura: CGFloat = 0

        for item in subviews {
            let tamanho = item.sizeThatFits(ProposedViewSize(width: largura, height: nil))
            // Não cabe nesta linha: começa outra.
            if x > 0, x + tamanho.width > largura {
                x = 0
                y += alturaDaLinha + espacamentoEntreLinhas
                alturaDaLinha = 0
            }
            x += tamanho.width
            maiorLargura = max(maiorLargura, x)
            x += espacamento
            alturaDaLinha = max(alturaDaLinha, tamanho.height)
        }
        return CGSize(width: maiorLargura, height: y + alturaDaLinha)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var alturaDaLinha: CGFloat = 0

        for item in subviews {
            let tamanho = item.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil))
            if x > bounds.minX, x + tamanho.width > bounds.maxX {
                x = bounds.minX
                y += alturaDaLinha + espacamentoEntreLinhas
                alturaDaLinha = 0
            }
            item.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(tamanho))
            x += tamanho.width + espacamento
            alturaDaLinha = max(alturaDaLinha, tamanho.height)
        }
    }
}
