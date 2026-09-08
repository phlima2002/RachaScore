import Foundation
import Observation

/// Who is signed in right now.
///
/// Only the account's id is remembered between launches — no password, no
/// token. If the account is later deleted the id simply stops resolving and
/// the app falls back to the sign-in screen.
@Observable
final class AuthSession {
    private static let storageKey = "signedInAccountID"

    private(set) var accountID: UUID?

    init() {
        if let stored = UserDefaults.standard.string(forKey: Self.storageKey) {
            accountID = UUID(uuidString: stored)
        }
    }

    var isSignedIn: Bool { accountID != nil }

    func signIn(as account: Account) {
        accountID = account.id
        UserDefaults.standard.set(account.id.uuidString, forKey: Self.storageKey)
    }

    func signOut() {
        accountID = nil
        UserDefaults.standard.removeObject(forKey: Self.storageKey)
    }
}
