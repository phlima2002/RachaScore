import SwiftUI

/// O "porteiro" do app: se tem alguém logado, mostra a lista de rachas;
/// se não, mostra a tela de login.
///
/// É aqui também que a `RachaStore` começa e para de ouvir o Firestore, junto
/// com a sessão: ao entrar, ela passa a acompanhar os rachas daquela conta; ao
/// sair, desliga tudo e esquece o que estava em memória, para nada de uma
/// conta aparecer na tela da próxima.
struct RootView: View {
    @Environment(AuthSession.self) private var session
    @Environment(RachaStore.self) private var loja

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
        .onChange(of: session.usuario?.id, initial: true) { _, identificador in
            if let identificador {
                loja.entrar(identificador)
            } else {
                loja.sair()
            }
        }
        .animation(.snappy, value: session.usuario)
        .animation(.snappy, value: session.verificandoSessao)
    }
}
