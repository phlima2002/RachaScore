import SwiftUI

/// Tela inicial depois do login: os rachas da conta, do mais novo para o
/// mais antigo. É aqui que começa a `NavigationStack` (navegação em pilha).
///
/// A lista não vem de um banco local: é a `RachaStore` que fica ouvindo o
/// Firestore e mantém `loja.rachas` sempre igual ao que está no servidor.
struct RachaListView: View {
    @Environment(AuthSession.self) private var session
    @Environment(RachaStore.self) private var loja

    let usuario: UsuarioLogado

    @State private var showingNewRacha = false
    @State private var pendingRacha: Racha?
    @State private var confirmingSignOut = false
    /// Racha que a pessoa pediu para apagar; abre a confirmação.
    @State private var rachaParaApagar: Racha?
    /// Aviso de sucesso ou erro mostrado no topo.
    @State private var aviso: Aviso?

    /// Os rachas desta conta. Não precisa filtrar: no Firestore eles já ficam
    /// guardados dentro da pasta do usuário, e as regras do servidor não
    /// deixam chegar aqui o racha de mais ninguém.
    private var rachas: [Racha] { loja.rachas }

    var body: some View {
        NavigationStack {
            Group {
                if loja.carregando && rachas.isEmpty {
                    ProgressView("Carregando seus rachas…")
                        .controlSize(.large)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if rachas.isEmpty {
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
                Text("Seus rachas ficam guardados na sua conta — é só entrar de novo, em qualquer celular, que eles voltam.")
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
        // Problema de conexão ou de permissão vira um aviso no topo, em vez de
        // uma tela quebrada sem explicação.
        .onChange(of: loja.erro) { _, novoErro in
            if let novoErro { aviso = .erro(novoErro) }
        }
        .aviso($aviso)
    }

    /// Apaga rachas arrastando a linha para o lado (times, partidas, gols e
    /// fotos vão junto, no servidor).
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
        loja.apagar(racha)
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
            LinhaAdaptavel {
                Text(racha.name)
                    .font(.headline)
                EspacadorAdaptavel()
                Text(racha.date, format: .dateTime.day().month(.abbreviated))
                    .font(.caption)
                    .foregroundStyle(Color.textoSecundario)
            }

            LinhaAdaptavel(espacamento: Espaco.s) {
                // As bolinhas só mostram as cores; para o VoiceOver elas
                // viram a lista com o nome dos times.
                HStack(spacing: Espaco.s) {
                    ForEach(racha.orderedTeams) { team in
                        TeamDot(team: team, size: 8)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(String(localized: "Times: \(racha.orderedTeams.map(\.name).joined(separator: ", "))"))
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
