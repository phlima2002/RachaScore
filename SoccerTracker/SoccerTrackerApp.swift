import FirebaseCore
import SwiftUI

/// Ponto de partida do app: é o primeiro código que roda ao abrir.
@main
struct SoccerTrackerApp: App {
    /// Quem está logado; é repassada para todas as telas pelo `.environment`.
    @State private var session: AuthSession
    /// A ponte com o Firestore — é por ela que todas as telas leem e gravam.
    @State private var loja: RachaStore

    init() {
        // O Firebase precisa ser ligado antes de qualquer coisa que fale com
        // ele. Por isso a sessão e a loja são criadas aqui dentro, logo
        // depois, e não como valor padrão das propriedades: assim a ordem fica
        // garantida.
        FirebaseApp.configure()
        _session = State(initialValue: AuthSession())
        _loja = State(initialValue: RachaStore())
    }

    /// A janela do app: abre a `RootView` com a sessão, a loja e o português
    /// nas datas disponíveis para todas as telas.
    ///
    /// Não existe mais banco local: os rachas moram no Firestore, que já
    /// guarda uma cópia no aparelho para o app funcionar sem internet.
    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(session)
                .environment(loja)
                .environment(\.locale, .app)
        }
    }
}
