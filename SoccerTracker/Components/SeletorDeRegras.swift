import SwiftUI

/// As duas regras de uma partida — limite de gols e duração —, usadas em
/// Novo racha, Editar racha e Nova partida.
///
/// Com a fonte normal, cada regra é um controle segmentado. Nos tamanhos de
/// acessibilidade do iOS o segmentado não cabe na largura da tela e corta o
/// texto ("10 min" vira "1…"), então cada regra vira um menu, que mostra o
/// rótulo e a opção escolhida por inteiro.
struct SeletorDeRegras: View {
    @Binding var limiteGols: Int
    @Binding var duracaoMinutos: Int

    @Environment(\.dynamicTypeSize) private var tamanhoDoTexto

    var body: some View {
        if tamanhoDoTexto.isAccessibilitySize {
            Picker("Gols", selection: $limiteGols) { opcoesDeGols }
                .pickerStyle(.menu)
            Picker("Minutos", selection: $duracaoMinutos) { opcoesDeMinutos }
                .pickerStyle(.menu)
        } else {
            Picker("Gols", selection: $limiteGols) { opcoesDeGols }
                .pickerStyle(.segmented)
            Picker("Minutos", selection: $duracaoMinutos) { opcoesDeMinutos }
                .pickerStyle(.segmented)
        }
    }

    @ViewBuilder
    private var opcoesDeGols: some View {
        Text("2 gols").tag(2)
        Text("3 gols").tag(3)
    }

    private var opcoesDeMinutos: some View {
        ForEach([7, 8, 9, 10], id: \.self) { minutos in
            Text("\(minutos) min").tag(minutos)
        }
    }
}
