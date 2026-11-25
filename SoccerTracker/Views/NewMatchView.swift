import SwiftUI

/// Nova partida: basta escolher os dois times. Os jogadores e as regras já
/// vêm do racha (mas as regras podem ser mudadas só para esta partida).
struct NewMatchView: View {
    @Environment(RachaStore.self) private var loja
    @Environment(\.dismiss) private var dismiss

    let racha: Racha
    var onCreate: (Match) -> Void

    @State private var homeTeam: Team?
    @State private var awayTeam: Team?
    @State private var goalLimit: Int
    @State private var lengthMinutes: Int

    /// Começa com as regras do racha já preenchidas.
    init(racha: Racha, onCreate: @escaping (Match) -> Void) {
        self.racha = racha
        self.onCreate = onCreate
        _goalLimit = State(initialValue: racha.goalLimit)
        _lengthMinutes = State(initialValue: racha.lengthMinutes)
    }

    /// Só deixa começar com dois times escolhidos e diferentes.
    private var canStart: Bool {
        guard let homeTeam, let awayTeam else { return false }
        return homeTeam.id != awayTeam.id
    }

    var body: some View {
        NavigationStack {
            Form {
                teamSection(title: String(localized: "Time 1"), selection: $homeTeam, other: awayTeam)
                teamSection(title: String(localized: "Time 2"), selection: $awayTeam, other: homeTeam)

                Section {
                    Picker("Gols", selection: $goalLimit) {
                        Text("2 gols").tag(2)
                        Text("3 gols").tag(3)
                    }
                    .pickerStyle(.segmented)

                    Picker("Minutos", selection: $lengthMinutes) {
                        ForEach([7, 8, 9, 10], id: \.self) { minutes in
                            Text("\(minutes) min").tag(minutes)
                        }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Esta partida termina em")
                } footer: {
                    Text("Já vem preenchido com as regras do racha.")
                }
            }
            .navigationTitle("Nova partida")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Começar") { start() }
                        .disabled(!canStart)
                }
            }
            .onAppear(perform: preselectTeams)
        }
    }

    /// Lista de times para escolher um lado. O time já escolhido do outro
    /// lado fica apagado e não pode ser tocado.
    private func teamSection(title: String, selection: Binding<Team?>, other: Team?) -> some View {
        Section(title) {
            ForEach(racha.orderedTeams) { team in
                Button {
                    selection.wrappedValue = team
                } label: {
                    HStack {
                        TeamBadge(team: team)
                            .foregroundStyle(.primary)
                        Spacer()
                        if team.players.isEmpty {
                            Text("sem jogadores")
                                .font(.caption)
                                .foregroundStyle(Color.textoSecundario)
                        }
                        if selection.wrappedValue?.id == team.id {
                            Image(systemName: "checkmark")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(.tint)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(other?.id == team.id)
                .opacity(other?.id == team.id ? 0.35 : 1)
            }
        }
    }

    /// Já deixa marcados os dois primeiros times, para agilizar.
    private func preselectTeams() {
        guard homeTeam == nil, awayTeam == nil else { return }
        let teams = racha.orderedTeams
        homeTeam = teams.first
        awayTeam = teams.dropFirst().first
    }

    /// Cria a partida no servidor, dentro do racha, e abre a tela dela. A
    /// partida já volta pronta — a gravação sobe em segundo plano, então o
    /// apito inicial não fica esperando a internet.
    private func start() {
        guard let homeTeam, let awayTeam else { return }
        let match = loja.criarPartida(
            em: racha,
            mandante: homeTeam,
            visitante: awayTeam,
            limiteGols: goalLimit,
            duracaoMinutos: lengthMinutes
        )
        onCreate(match)
        dismiss()
    }
}
