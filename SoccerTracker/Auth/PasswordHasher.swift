import CryptoKit
import Foundation

/// Proteção da senha da conta local.
///
/// A senha nunca é salva. O que se guarda é um "hash": o resultado de passar a
/// senha por uma conta matemática de mão única (PBKDF2-HMAC-SHA256, feita com
/// o CryptoKit da Apple). Dá para conferir se uma senha bate com o hash, mas
/// não dá para voltar do hash para a senha.
///
/// - O "salt" é um valor aleatório diferente para cada conta: duas pessoas
///   com a mesma senha ficam com hashes diferentes.
/// - As 60.000 repetições deixam cada tentativa lenta, o que dificulta
///   adivinhar a senha testando milhões de opções.
///
/// Como as contas ficam só no celular, a ideia é proteger contra alguém que
/// leia o banco de dados do app.
enum PasswordHasher {
    static let iterations = 60_000
    static let keyLength = 32
    static let saltLength = 16

    /// Gera 16 bytes aleatórios para servir de salt.
    static func makeSalt() -> Data {
        var bytes = [UInt8](repeating: 0, count: saltLength)
        if SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes) != errSecSuccess {
            // Quase impossível de acontecer; se o gerador seguro falhar, usa o
            // gerador aleatório comum em vez de devolver um salt previsível.
            bytes = (0..<saltLength).map { _ in UInt8.random(in: .min ... .max) }
        }
        return Data(bytes)
    }

    /// Calcula o hash de uma senha com um salt.
    static func hash(_ password: String, salt: Data) -> Data {
        pbkdf2(password: password, salt: salt)
    }

    /// Confere uma senha: calcula o hash dela e compara com o guardado.
    /// A comparação olha todos os bytes sempre, levando o mesmo tempo, para o
    /// tempo de resposta não dar pistas de quanto da senha estava certo.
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
    //
    // O algoritmo: aplica HMAC-SHA256 repetidas vezes, começando pelo salt, e
    // combina (XOR) todos os resultados. Repete por blocos até ter 32 bytes.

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
