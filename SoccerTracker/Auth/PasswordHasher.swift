import CryptoKit
import Foundation

/// Password hashing for the local account.
///
/// PBKDF2-HMAC-SHA256, implemented on top of CryptoKit's HMAC so there's no
/// CommonCrypto bridging to get wrong. A fresh random salt per account, and
/// enough iterations that guessing a password from the stored hash is slow.
///
/// This is deliberately modest: the accounts live only on this phone, so the
/// threat being defended against is someone reading the app's database, not a
/// leaked server dump.
enum PasswordHasher {
    static let iterations = 60_000
    static let keyLength = 32
    static let saltLength = 16

    static func makeSalt() -> Data {
        var bytes = [UInt8](repeating: 0, count: saltLength)
        if SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes) != errSecSuccess {
            // Vanishingly unlikely; fall back to the system RNG rather than
            // silently handing back a predictable salt.
            bytes = (0..<saltLength).map { _ in UInt8.random(in: .min ... .max) }
        }
        return Data(bytes)
    }

    static func hash(_ password: String, salt: Data) -> Data {
        pbkdf2(password: password, salt: salt)
    }

    /// Compares in constant time so a wrong password can't be narrowed down by
    /// how long the check takes.
    static func verify(_ password: String, salt: Data, expected: Data) -> Bool {
        let candidate = pbkdf2(password: password, salt: salt)
        guard candidate.count == expected.count else { return false }
        var difference: UInt8 = 0
        for (lhs, rhs) in zip(candidate, expected) {
            difference |= lhs ^ rhs
        }
        return difference == 0
    }

    // MARK: - PBKDF2

    private static func pbkdf2(password: String, salt: Data) -> Data {
        let key = SymmetricKey(data: Data(password.utf8))
        var output = Data()
        var blockIndex: UInt32 = 1

        while output.count < keyLength {
            var blockSalt = salt
            withUnsafeBytes(of: blockIndex.bigEndian) { blockSalt.append(contentsOf: $0) }

            var u = Data(HMAC<SHA256>.authenticationCode(for: blockSalt, using: key))
            var accumulated = u

            for _ in 1..<iterations {
                u = Data(HMAC<SHA256>.authenticationCode(for: u, using: key))
                for index in accumulated.indices {
                    accumulated[index] ^= u[index]
                }
            }

            output.append(accumulated)
            blockIndex += 1
        }

        return output.prefix(keyLength)
    }
}
