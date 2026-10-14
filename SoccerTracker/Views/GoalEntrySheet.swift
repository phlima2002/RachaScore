import SwiftUI
import SwiftData

/// Records one goal: who scored, who assisted, and optionally the minute.
struct GoalEntrySheet: View {
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    let match: Match
    /// The side the goal counts FOR.
    let side: TeamSide

    @State private var scorer: Player?
    @State private var assister: Player?
    @State private var isOwnGoal = false
    @State private var recordMinute = false
    @State private var minute = 1

    private var scorerCandidates: [Player] {
        match.squad(isOwnGoal ? side.opposite : side)
    }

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
                            .foregroundStyle(.secondary)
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
                        HStack(spacing: 8) {
                            Text("Minuto")
                            Spacer(minLength: 8)
                            TextField("0", value: $minute, format: .number)
                                .keyboardType(.numberPad)
                                .multilineTextAlignment(.trailing)
                                .monospacedDigit()
                                .frame(width: 46)
                            Text("'")
                                .foregroundStyle(.secondary)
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

    private func selectionRow(name: String, player: Player? = nil, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                if let player {
                    PlayerAvatar(player: player, size: 28)
                }
                Text(name)
                    .foregroundStyle(.primary)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.tint)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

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
