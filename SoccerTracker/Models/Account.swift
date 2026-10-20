import Foundation
import SwiftData

/// Conta local do usuário.
///
/// Tudo fica guardado no próprio celular: não existe servidor e nada sai do
/// aparelho. A senha em si nunca é salva — só o hash PBKDF2 dela e o "salt"
/// aleatório usado para gerar esse hash (veja `PasswordHasher`).
@Model
final class Account: Identifiable {
    var id: UUID = UUID()
    var name: String = ""
    /// O e-mail do jeito que a pessoa digitou, para mostrar na tela.
    var email: String = ""
    /// O e-mail em minúsculas e sem espaços, usado nas buscas — assim
    /// "Pedro@X.com" e "pedro@x.com" são a mesma conta.
    var emailKey: String = ""
    var passwordHash: Data = Data()
    var passwordSalt: Data = Data()
    var createdAt: Date = Date()

    /// Cria a conta: gera um salt novo e guarda só o hash da senha.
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
    /// Normaliza o e-mail: tira os espaços das pontas e deixa tudo em
    /// minúsculas. É a "chave" usada para encontrar a conta.
    static func key(for email: String) -> String {
        email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
    /// Confere se a senha digitada está correta, recalculando o hash com o
    /// mesmo salt e comparando com o que está guardado.
    func matches(password: String) -> Bool {
        PasswordHasher.verify(password, salt: passwordSalt, expected: passwordHash)
    }

    /// Cria a conta com o salt e o hash já calculados (o cadastro calcula o
    /// hash fora da linha principal, para a tela não travar).
    init(name: String, email: String, salt: Data, hash: Data) {
        self.id = UUID()
        self.name = name
        self.email = email
        self.emailKey = Account.key(for: email)
        self.passwordSalt = salt
        self.passwordHash = hash
        self.createdAt = Date()
    }

    /// Troca a senha: gera um salt novo e um hash novo.
    func updatePassword(_ newPassword: String) {
        let salt = PasswordHasher.makeSalt()
        passwordSalt = salt
        passwordHash = PasswordHasher.hash(newPassword, salt: salt)
    }

    /// Só o primeiro nome, para cumprimentar a pessoa ("Oi Pedro").
    var shortName: String {
        name.split(separator: " ").first.map(String.init) ?? name
    }
}
