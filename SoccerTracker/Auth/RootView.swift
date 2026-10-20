import SwiftUI
import SwiftData

/// O "porteiro" do app: se tem alguém logado, mostra a lista de rachas;
/// se não, mostra a tela de login.
struct RootView: View {
    @Environment(AuthSession.self) private var session
    @Query private var accounts: [Account]

    private var signedInAccount: Account? {
        guard let id = session.accountID else { return nil }
        return accounts.first { $0.id == id }
    }

    var body: some View {
        if let account = signedInAccount {
            RachaListView(account: account)
        } else {
            AuthView()
        }
    }
}
