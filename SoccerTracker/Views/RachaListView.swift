import SwiftUI
import SwiftData

/// Tela inicial depois do login: os rachas da conta, do mais novo para o
/// mais antigo. É aqui que começa a `NavigationStack` (navegação em pilha).
struct RachaListView: View {
    @Environment(\.modelContext) private var context
    @Environment(AuthSession.self) private var session
    @Query(sort: \Racha.date, order: .reverse) private var allRachas: [Racha]

    let account: Account

    @State private var showingNewRacha = false
    @State private var pendingRacha: Racha?
    @State private var confirmingSignOut = false

    /// Só os rachas desta conta. O filtro é feito aqui, e não na busca do
    /// banco, porque são poucos rachas por celular e assim a busca fica simples.
    private var rachas: [Racha] {
        allRachas.filter { $0.ownerID == account.id }
    }

    var body: some View {
        NavigationStack {
            Group {
                if rachas.isEmpty {
                    ContentUnavailableView {
                        Label("Nenhum racha ainda", systemImage: "soccerball")
                    } description: {
                        Text("Oi \(account.shortName) — crie um racha, monte os times, e todas as partidas da noite ficam dentro dele.")
                    } actions: {
                        Button("Novo racha") { showingNewRacha = true }
                            .buttonStyle(.borderedProminent)
                    }
                } else {
                    List {
                        ForEach(rachas) { racha in
                            NavigationLink {
                                RachaDetailView(racha: racha)
                            } label: {
                                RachaRow(racha: racha)
                            }
                        }
                        .onDelete(perform: deleteRachas)
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Rachas")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Section(account.email) {
                            Button(role: .destructive) {
                                confirmingSignOut = true
                            } label: {
                                Label("Sair", systemImage: "rectangle.portrait.and.arrow.right")
                            }
                        }
                    } label: {
                        Label("Conta", systemImage: "person.crop.circle")
                    }
                }
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showingNewRacha = true
                    } label: {
                        Label("Novo racha", systemImage: "plus")
                    }
                }
            }
            .confirmationDialog(
                String(localized: "Sair da conta de \(account.name)?"),
                isPresented: $confirmingSignOut,
                titleVisibility: .visible
            ) {
                Button("Sair", role: .destructive) { session.signOut() }
                Button("Cancelar", role: .cancel) { }
            } message: {
                Text("Seus rachas ficam neste celular — é só entrar de novo que eles voltam.")
            }
            .sheet(isPresented: $showingNewRacha) {
                NewRachaView(ownerID: account.id) { racha in
                    pendingRacha = racha
                }
            }
            .navigationDestination(item: $pendingRacha) { racha in
                RachaDetailView(racha: racha)
            }
        }
    }

    /// Apaga rachas arrastando a linha para o lado (times, partidas e gols
    /// vão junto, por causa da cascata).
    private func deleteRachas(at offsets: IndexSet) {
        for index in offsets {
            context.delete(rachas[index])
        }
    }
}

/// Uma linha da lista: nome, data, cores dos times, quantas partidas e o
/// selo "AO VIVO".
private struct RachaRow: View {
    let racha: Racha

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(racha.name)
                    .font(.headline)
                Spacer()
                Text(racha.date, format: .dateTime.day().month(.abbreviated))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 8) {
                ForEach(racha.orderedTeams) { team in
                    TeamDot(team: team, size: 8)
                }
                Text(matchSummary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if racha.liveMatch != nil {
                    Text("AO VIVO")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.green.opacity(0.18), in: Capsule())
                        .foregroundStyle(.green)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var matchSummary: String {
        let count = racha.matches.count
        guard count > 0 else { return String(localized: "Nenhuma partida ainda") }
        return pluralized(count, "partida", "partidas")
    }
}
