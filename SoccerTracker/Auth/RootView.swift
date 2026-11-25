import SwiftUI

/// O "porteiro" do app: se tem alguém logado, mostra a lista de rachas;
/// se não, mostra a tela de login.
struct RootView: View {
    @Environment(AuthSession.self) private var session

    var body: some View {
        Group {
            if session.verificandoSessao {
                // Enquanto o Firebase confere se já havia alguém logado.
                // Sem isso a tela de login apareceria por um instante antes
                // de a sessão salva ser reconhecida.
                ProgressView()
                    .controlSize(.large)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color(.systemGroupedBackground))
            } else if let usuario = session.usuario {
                RachaListView(usuario: usuario)
            } else {
                AuthView()
            }
        }
        .task { session.comecarAObservar() }
        .animation(.snappy, value: session.usuario)
        .animation(.snappy, value: session.verificandoSessao)
    }
}
