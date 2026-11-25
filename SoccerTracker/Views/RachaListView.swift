import SwiftUI
import SwiftData

/// Tela inicial depois do login: os rachas da conta, do mais novo para o
/// mais antigo. É aqui que começa a `NavigationStack` (navegação em pilha).
struct RachaListView: View {
    @Environment(\.modelContext) private var context
    @Environment(AuthSession.self) private var session
    @Query(sort: \Racha.date, order: .reverse) private var allRachas: [Racha]

    let usuario: UsuarioLogado

    @State private var showingNewRacha = false
    @State private var pendingRacha: Racha?
    @State private var confirmingSignOut = false
    /// Racha que a pessoa pediu para apagar; abre a confirmação.
    @State private var rachaParaApagar: Racha?
    /// Aviso de sucesso ou erro mostrado no topo.
    @State private var aviso: Aviso?

    /// Só os rachas desta conta. O filtro é feito aqui, e não na busca do
    /// banco, porque são poucos rachas por celular e assim a busca fica simples.
    private var rachas: [Racha] {
        allRachas.filter { $0.ownerID == usuario.id }
    }

    var body: some View {
        NavigationStack {
            Group {
                if rachas.isEmpty {
                    ContentUnavailableView {
                        Label("Nenhum racha ainda", systemImage: "soccerball")
                    } description: {
                        Text("Oi \(usuario.primeiroNome) — crie um racha, monte os times, e todas as partidas da noite ficam dentro dele.")
                    } actions: {
                        Button("Novo racha") { showingNewRacha = true }
                            .buttonStyle(.principal)
                            .frame(maxWidth: 220)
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
                        Section(usuario.email) {
                            Button(role: .destructive) {
                                confirmingSignOut = true
                            } label: {
                                Label("Sair", systemImage: "rectangle.portrait.and.arrow.right")
                            }
                        }
                    } label: {
                        // Ícone + primeiro nome: dá para saber o que o botão faz
                        // sem precisar lembrar o significado do ícone.
                        HStack(spacing: Espaco.xs) {
                            Image(systemName: "person.crop.circle")
                            Text(usuario.primeiroNome)
                        }
                        .accessibilityLabel(String(localized: "Conta de \(usuario.nome)"))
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
                String(localized: "Sair da conta de \(usuario.nome)?"),
                isPresented: $confirmingSignOut,
                titleVisibility: .visible
            ) {
                Button("Sair", role: .destructive) { try? session.sair() }
                Button("Cancelar", role: .cancel) { }
            } message: {
                Text("Seus rachas ficam neste celular — é só entrar de novo que eles voltam.")
            }
            .confirmationDialog(
                String(localized: "Apagar \(rachaParaApagar?.name ?? "")?"),
                isPresented: Binding(
                    get: { rachaParaApagar != nil },
                    set: { if !$0 { rachaParaApagar = nil } }
                ),
                titleVisibility: .visible,
                presenting: rachaParaApagar
            ) { racha in
                Button("Apagar racha", role: .destructive) { apagar(racha) }
                Button("Cancelar", role: .cancel) { }
            } message: { racha in
                Text("Também serão apagados \(pluralized(racha.matches.count, "partida", "partidas")) e \(pluralized(racha.totalGoals, "gol", "gols")). Isso não pode ser desfeito.")
            }
            .sheet(isPresented: $showingNewRacha) {
                NewRachaView(ownerID: usuario.id) { racha in
                    pendingRacha = racha
                    aviso = .sucesso(String(localized: "Racha criado"))
                }
            }
            .navigationDestination(item: $pendingRacha) { racha in
                RachaDetailView(racha: racha)
            }
        }
        .aviso($aviso)
    }

    /// Apaga rachas arrastando a linha para o lado (times, partidas e gols
    /// vão junto, por causa da cascata).
    ///
    /// Não apaga direto: primeiro pede confirmação, dizendo quantas partidas e
    /// gols vão junto (o racha inteiro some de uma vez e não dá para desfazer).
    private func deleteRachas(at offsets: IndexSet) {
        guard let index = offsets.first else { return }
        rachaParaApagar = rachas[index]
    }

    /// Apaga de fato, depois da confirmação, e avisa.
    private func apagar(_ racha: Racha) {
        let nome = racha.name
        context.delete(racha)
        rachaParaApagar = nil
        aviso = .sucesso(String(localized: "\(nome) apagado"))
    }
}

/// Uma linha da lista: nome, data, cores dos times, quantas partidas e o
/// selo "AO VIVO".
private struct RachaRow: View {
    let racha: Racha

    var body: some View {
        VStack(alignment: .leading, spacing: Espaco.s) {
            HStack {
                Text(racha.name)
                    .font(.headline)
                Spacer()
                Text(racha.date, format: .dateTime.day().month(.abbreviated))
                    .font(.caption)
                    .foregroundStyle(Color.textoSecundario)
            }

            HStack(spacing: Espaco.s) {
                ForEach(racha.orderedTeams) { team in
                    TeamDot(team: team, size: 8)
                }
                Text(matchSummary)
                    .font(.caption)
                    .foregroundStyle(Color.textoSecundario)
                if racha.liveMatch != nil {
                    Text("AO VIVO")
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, Espaco.s)
                        .padding(.vertical, Espaco.xxs)
                        .background(Color.destaque.opacity(0.12), in: Capsule())
                        .foregroundStyle(Color.destaque)
                }
            }
        }
        .padding(.vertical, Espaco.xs)
    }

    private var matchSummary: String {
        let count = racha.matches.count
        guard count > 0 else { return String(localized: "Nenhuma partida ainda") }
        return pluralized(count, "partida", "partidas")
    }
}
