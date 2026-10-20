import Foundation
import Observation

/// Quem está logado agora.
///
/// Entre uma abertura e outra do app, só o id da conta fica guardado (no
/// `UserDefaults`) — nada de senha ou token. Se a conta for apagada, o id
/// deixa de achar alguém e o app volta para a tela de login.
@Observable
final class AuthSession {
    private static let storageKey = "signedInAccountID"

    private(set) var accountID: UUID?

    /// Ao abrir o app, recupera o id de quem estava logado da última vez.
    init() {
        if let stored = UserDefaults.standard.string(forKey: Self.storageKey) {
            accountID = UUID(uuidString: stored)
        }
    }

    var isSignedIn: Bool { accountID != nil }

    /// Entra com uma conta e lembra dela para a próxima vez.
    func signIn(as account: Account) {
        accountID = account.id
        UserDefaults.standard.set(account.id.uuidString, forKey: Self.storageKey)
    }

    /// Sai da conta e esquece o id guardado.
    func signOut() {
        accountID = nil
        UserDefaults.standard.removeObject(forKey: Self.storageKey)
    }
}
