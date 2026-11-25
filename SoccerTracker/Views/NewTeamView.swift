import SwiftUI

/// Acrescentar um time a um racha que já está rolando — quando chega gente
/// suficiente para mais um.
///
/// Aqui só entram nome e cor: os jogadores são cadastrados em seguida, na
/// tela de editar o time, que é onde eles já são adicionados normalmente.
struct NewTeamView: View {
    @Environment(RachaStore.self) private var loja
    @Environment(\.dismiss) private var dismiss

    let racha: Racha

    @State private var nome = ""
    @State private var cor: Int

    init(racha: Racha) {
        self.racha = racha
        // Começa na próxima cor da lista, para o time novo não nascer com a
        // mesma camisa de um que já está no racha.
        _cor = State(initialValue: racha.teams.count % TeamPalette.colors.count)
    }

    private var podeCriar: Bool { !nome.trimmedText.isEmpty }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    CampoRotulado(rotulo: String(localized: "Nome do time"), texto: $nome, exemplo: String(localized: "Coletes"))
                        .textInputAutocapitalization(.words)

                    VStack(alignment: .leading, spacing: Espaco.xs) {
                        RotuloDeCampo(String(localized: "Cor da camisa"))
                        SeletorDeCor(selecionada: $cor)
                    }
                } header: {
                    Text("Time")
                } footer: {
                    Text("Depois de criar, toque em Editar time para cadastrar os jogadores.")
                }
            }
            .navigationTitle("Novo time")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Criar") { criar() }
                        .disabled(!podeCriar)
                }
            }
        }
    }

    private func criar() {
        loja.adicionarTime(nome: nome.trimmedText, cor: cor, em: racha)
        dismiss()
    }
}
