import FirebaseAuth
import Foundation
import Observation

/// Os dados de quem está logado, do jeito que as telas precisam.
///
/// O `id` é o UID que o Firebase gera para a conta. É ele que amarra os
/// rachas ao dono — tanto no app quanto nas regras de segurança do Firestore.
struct UsuarioLogado: Identifiable, Equatable {
    let id: String
    let nome: String
    let email: String

    /// Só o primeiro nome, para cumprimentar a pessoa ("Oi Pedro").
    var primeiroNome: String {
        nome.split(separator: " ").first.map(String.init) ?? nome
    }

    init(id: String, nome: String, email: String) {
        self.id = id
        self.nome = nome
        self.email = email
    }

    init(_ usuario: User) {
        self.id = usuario.uid
        self.nome = usuario.displayName ?? ""
        self.email = usuario.email ?? ""
    }
}

/// Quem está logado agora, conversando com o Firebase Authentication.
///
/// Antes a conta era local: o app guardava o hash da senha no próprio
/// aparelho. Agora quem cuida disso é o Firebase — a senha nunca passa pelo
/// nosso código, e a sessão vale em qualquer aparelho que fizer login.
@Observable
final class AuthSession {
    /// Nulo quando ninguém está logado.
    private(set) var usuario: UsuarioLogado?

    /// Verdadeiro até o Firebase dizer se havia alguém logado. Evita o
    /// "pisca-pisca" de mostrar a tela de login por um instante ao abrir o
    /// app com uma sessão já salva.
    private(set) var verificandoSessao = true

    private var observador: AuthStateDidChangeListenerHandle?

    /// Começa a ouvir o Firebase. Precisa ser chamado depois do
    /// `FirebaseApp.configure()`, por isso não fica no `init`.
    func comecarAObservar() {
        guard observador == nil else { return }
        observador = Auth.auth().addStateDidChangeListener { [weak self] _, usuarioFirebase in
            guard let self else { return }
            self.usuario = usuarioFirebase.map(UsuarioLogado.init)
            self.verificandoSessao = false
        }
    }

    deinit {
        if let observador {
            Auth.auth().removeStateDidChangeListener(observador)
        }
    }

    var estaLogado: Bool { usuario != nil }

    // MARK: - Ações

    /// Cria a conta e já deixa a pessoa logada.
    func criarConta(nome: String, email: String, senha: String) async throws {
        do {
            let resultado = try await Auth.auth().createUser(withEmail: email, password: senha)

            // O Firebase guarda o nome como "displayName" do usuário. Sem
            // isso a conta existiria só com o e-mail.
            let alteracao = resultado.user.createProfileChangeRequest()
            alteracao.displayName = nome
            try await alteracao.commitChanges()

            // O observador acima já disparou, mas antes do nome ser gravado.
            // Atualiza aqui para a tela não aparecer sem o nome.
            usuario = UsuarioLogado(id: resultado.user.uid, nome: nome, email: resultado.user.email ?? email)
        } catch {
            throw ErroDeAutenticacao(error)
        }
    }

    /// Entra numa conta que já existe.
    func entrar(email: String, senha: String) async throws {
        do {
            _ = try await Auth.auth().signIn(withEmail: email, password: senha)
        } catch {
            throw ErroDeAutenticacao(error)
        }
    }

    /// Sai da conta neste aparelho.
    func sair() throws {
        do {
            try Auth.auth().signOut()
            usuario = nil
        } catch {
            throw ErroDeAutenticacao(error)
        }
    }
}
