import Foundation
import SwiftData

/// A local account. Everything lives on this device — there is no server and
/// nothing leaves the phone.
///
/// The password itself is never stored: only a PBKDF2 hash and the random salt
/// it was derived with.
@Model
final class Account: Identifiable {
    var id: UUID = UUID()
    var name: String = ""
    /// The address as the person typed it, for display.
    var email: String = ""
    /// Lowercased and trimmed, used for lookups so casing never locks anyone out.
    var emailKey: String = ""
    var passwordHash: Data = Data()
    var passwordSalt: Data = Data()
    var createdAt: Date = Date()

    init(name: String, email: String, password: String) {
        let salt = PasswordHasher.makeSalt()
        self.id = UUID()
        self.name = name
        self.email = email
        self.emailKey = Account.key(for: email)
        self.passwordSalt = salt
        self.passwordHash = PasswordHasher.hash(password, salt: salt)
        self.createdAt = Date()
    }

    static func key(for email: String) -> String {
        email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    func matches(password: String) -> Bool {
        PasswordHasher.verify(password, salt: passwordSalt, expected: passwordHash)
    }

    func updatePassword(_ newPassword: String) {
        let salt = PasswordHasher.makeSalt()
        passwordSalt = salt
        passwordHash = PasswordHasher.hash(newPassword, salt: salt)
    }

    /// First name, for greeting the person without shouting their full name.
    var shortName: String {
        name.split(separator: " ").first.map(String.init) ?? name
    }
}
