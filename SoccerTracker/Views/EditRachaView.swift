import SwiftUI

/// Editar um racha que já existe: nome, local e as regras padrão.
///
/// Os campos são cópias — só vão para o racha (e para o servidor) quando a
/// pessoa toca em "Salvar". Assim "Cancelar" cancela de verdade, em vez de
/// deixar pelo caminho o que foi digitado.
struct EditRachaView: View {
    @Environment(RachaStore.self) private var loja
    @Environment(\.dismiss) private var dismiss

    let racha: Racha

    @State private var nome: String
    @State private var local: String
    @State private var limiteGols: Int
    @State private var duracaoMinutos: Int

    init(racha: Racha) {
        self.racha = racha
        _nome = State(initialValue: racha.name)
        _local = State(initialValue: racha.venue)
        _limiteGols = State(initialValue: racha.goalLimit)
        _duracaoMinutos = State(initialValue: racha.lengthMinutes)
    }

    private var podeSalvar: Bool { !nome.trimmedText.isEmpty }

    var body: some View {
        NavigationStack {
            Form {
                Section("Racha") {
                    CampoRotulado(rotulo: String(localized: "Nome do racha"), texto: $nome, exemplo: String(localized: "Racha de quinta"))
                        .textInputAutocapitalization(.sentences)
                    CampoRotulado(rotulo: String(localized: "Local (opcional)"), texto: $local, exemplo: String(localized: "Arena Society"))
                        .textInputAutocapitalization(.words)
                }

                Section {
                    Picker("Gols", selection: $limiteGols) {
                        Text("2 gols").tag(2)
                        Text("3 gols").tag(3)
                    }
                    .pickerStyle(.segmented)

                    Picker("Minutos", selection: $duracaoMinutos) {
                        ForEach([7, 8, 9, 10], id: \.self) { minutos in
                            Text("\(minutos) min").tag(minutos)
                        }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Toda partida termina em")
                } footer: {
                    Text("Vale para as próximas partidas. As que já começaram ficam com as regras que tinham.")
                }
            }
            .navigationTitle("Editar racha")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") { salvar() }
                        .disabled(!podeSalvar)
                }
            }
        }
    }

    private func salvar() {
        racha.name = nome.trimmedText
        racha.venue = local.trimmedText
        racha.goalLimit = limiteGols
        racha.lengthMinutes = duracaoMinutos
        loja.salvar(racha)
        dismiss()
    }
}
