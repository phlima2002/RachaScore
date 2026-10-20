import SwiftUI
import SwiftData

/// Registra um gol: quem fez, quem deu a assistência e, se quiser, o minuto.
struct GoalEntrySheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let match: Match
    /// O lado para o qual o gol vai contar.
    let side: TeamSide

    @State private var scorer: Player?
    @State private var assister: Player?
    @State private var isOwnGoal = false
    @State private var recordMinute = false
    @State private var minute = 1

    /// Quem pode ter feito o gol: o próprio time, ou o adversário quando é
    /// gol contra.
    private var scorerCandidates: [Player] {
        match.squad(isOwnGoal ? side.opposite : side)
    }

    /// Quem pode ter dado a assistência: o time do gol, menos o autor.
    private var assistCandidates: [Player] {
        match.squad(side).filter { $0.id != scorer?.id }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Gol contra", isOn: $isOwnGoal)
                } footer: {
                    if isOwnGoal {
                        Text("Escolha o jogador do \(match.teamName(side.opposite)) que fez contra. O gol conta para o \(match.teamName(side)).")
                    }
                }

                Section("Quem fez o gol") {
                    if scorerCandidates.isEmpty {
                        Text("Esse time ainda não tem jogadores.")
                            .foregroundStyle(Color.textoSecundario)
                    } else {
                        ForEach(scorerCandidates) { player in
                            selectionRow(name: player.name, player: player, isSelected: scorer?.id == player.id) {
                                scorer = player
                                if assister?.id == player.id { assister = nil }
                            }
                        }
                    }
                }

                if !isOwnGoal {
                    Section("Assistência") {
                        selectionRow(name: String(localized: "Sem assistência"), isSelected: assister == nil) {
                            assister = nil
                        }
                        ForEach(assistCandidates) { player in
                            selectionRow(name: player.name, player: player, isSelected: assister?.id == player.id) {
                                assister = player
                            }
                        }
                    }
                }

                Section {
                    Toggle("Anotar o minuto", isOn: $recordMinute)
                    if recordMinute {
                        HStack(spacing: Espaco.s) {
                            Text("Minuto")
                            Spacer(minLength: 8)
                            TextField("0", value: $minute, format: .number)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                                .monospacedDigit()
                                .frame(width: 46)
                            Text("'")
                                .foregroundStyle(Color.textoSecundario)
                            Stepper("Minuto", value: $minute, in: 1...(match.lengthMinutes + 5))
                                .labelsHidden()
                        }
                    }
                }
            }
            .navigationTitle("Gol — \(match.teamName(side))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Salvar") { save() }
                        .disabled(scorer == nil)
                }
            }
            .onChange(of: isOwnGoal) { _, _ in
                scorer = nil
                assister = nil
            }
        }
    }

    /// Uma linha que se marca com ✓ ao tocar (como um botão de opção).
    private func selectionRow(name: String, player: Player? = nil, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: Espaco.m) {
                if let player {
                    PlayerAvatar(player: player, size: 28)
                }
                Text(name)
                    .foregroundStyle(.primary)
                    .fontWeight(isSelected ? .semibold : .regular)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Color.destaque)
                }
            }
        }
        // Estado pressionado: a linha escurece de leve ao ser tocada.
        .buttonStyle(LinhaSelecionavelStyle())
        // Estado selecionado: fundo verde claro, além do ✓.
        .listRowBackground(isSelected ? Color.destaque.opacity(0.12) : nil)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// Salva o gol: cria o `Goal`, liga autor, assistente e partida e fecha
    /// a folha. O placar se atualiza sozinho, porque é calculado pelos gols.
    private func save() {
        guard let scorer else { return }
        let goal = Goal(
            scorer: nil,
            assister: nil,
            minute: recordMinute ? minute : 0,
            isOwnGoal: isOwnGoal
        )
        context.insert(goal)
        goal.scorer = scorer
        goal.assister = isOwnGoal ? nil : assister
        goal.match = match
        dismiss()
    }
}
