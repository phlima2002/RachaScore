import FirebaseCore
import SwiftUI
import SwiftData

/// Ponto de partida do app: é o primeiro código que roda ao abrir.
@main
struct SoccerTrackerApp: App {
    private let container: ModelContainer
    /// Quem está logado; é repassada para todas as telas pelo `.environment`.
    @State private var session: AuthSession

    init() {
        // O Firebase precisa ser ligado antes de qualquer coisa que fale com
        // ele. Por isso a sessão é criada aqui dentro, logo depois, e não como
        // valor padrão da propriedade: assim a ordem fica garantida.
        FirebaseApp.configure()
        _session = State(initialValue: AuthSession())

        // Banco local do SwiftData. Por enquanto ele ainda guarda os rachas;
        // a autenticação já saiu daqui e foi para o Firebase.
        let schema = Schema([
            Racha.self,
            Team.self,
            Player.self,
            Match.self,
            Goal.self
        ])
        let configuration = ModelConfiguration(schema: schema)

        do {
            container = try ModelContainer(for: schema, configurations: configuration)
        } catch {
            #if DEBUG
            // O banco salvo é de uma versão antiga do modelo e não dá para
            // converter. Durante o desenvolvimento isso é esperado: apaga e
            // começa um banco limpo em vez de travar ao abrir. Isso só roda no
            // modo DEBUG — nunca numa versão publicada.
            SoccerTrackerApp.deleteStore(at: configuration.url)
            do {
                container = try ModelContainer(for: schema, configurations: configuration)
            } catch {
                fatalError("Could not create the data store even after resetting it: \(error)")
            }
            #else
            fatalError("Could not open the data store: \(error)")
            #endif
        }
    }

    /// A janela do app: abre a `RootView` com a sessão, o português nas
    /// datas e o banco de dados disponíveis para todas as telas.
    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(session)
                .environment(\.locale, .app)
        }
        .modelContainer(container)
    }

    /// Apaga os arquivos do banco (o principal e os dois auxiliares do SQLite).
    private static func deleteStore(at url: URL) {
        let manager = FileManager.default
        for path in [url.path, url.path + "-shm", url.path + "-wal"] {
            try? manager.removeItem(atPath: path)
        }
    }
}
