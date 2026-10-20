import SwiftUI
import SwiftData

/// Tela de login: entrar numa conta que já existe ou criar uma nova.
struct AuthView: View {
    @Environment(\.modelContext) private var context
    @Environment(AuthSession.self) private var session
    @Query(sort: \Account.createdAt) private var accounts: [Account]

    private enum Mode {
        case signIn
        case signUp
    }

    private enum Field: Hashable {
        case name, email, password, confirmation
    }

    @State private var mode: Mode = .signIn
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var confirmation = ""
    @State private var errorMessage: String?
    @FocusState private var focusedField: Field?

    private var isSignUp: Bool { mode == .signUp }

    var body: some View {
        ScrollView {
            VStack(spacing: 26) {
                header

                VStack(spacing: 0) {
                    if isSignUp {
                        field(
                            title: String(localized: "Nome"),
                            text: $name,
                            field: .name,
                            content: .name,
                            keyboard: .default,
                            submit: .next
                        )
                        Divider().padding(.leading, 16)
                    }

                    field(
                        title: String(localized: "E-mail"),
                        text: $email,
                        field: .email,
                        content: .emailAddress,
                        keyboard: .emailAddress,
                        submit: .next
                    )
                    Divider().padding(.leading, 16)

                    secureField(
                        title: String(localized: "Senha"),
                        text: $password,
                        field: .password,
                        content: isSignUp ? .newPassword : .password,
                        submit: isSignUp ? .next : .go
                    )

                    if isSignUp {
                        Divider().padding(.leading, 16)
                        secureField(
                            title: String(localized: "Confirmar senha"),
                            text: $confirmation,
                            field: .confirmation,
                            content: .newPassword,
                            submit: .go
                        )
                    }
                }
                .background(Color(.secondarySystemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                if let errorMessage {
                    Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .transition(.opacity)
                }

                Button(action: submit) {
                    Text(isSignUp ? "Criar conta" : "Entrar")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)

                Button {
                    withAnimation(.snappy) {
                        mode = isSignUp ? .signIn : .signUp
                        errorMessage = nil
                        password = ""
                        confirmation = ""
                    }
                } label: {
                    Text(isSignUp ? "Já tem conta? Entrar" : "Ainda não tem conta? Criar")
                        .font(.footnote)
                }

                Text("Sua conta fica só neste celular. Nada é enviado para lugar nenhum.")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.top, 4)
            }
            .padding(20)
            .frame(maxWidth: 460)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemGroupedBackground))
        .scrollDismissesKeyboard(.interactively)
        .onAppear {
            if accounts.isEmpty { mode = .signUp }
        }
        .animation(.snappy, value: isSignUp)
    }

    // MARK: - Partes da tela

    private var header: some View {
        VStack(spacing: 10) {
            Image(systemName: "soccerball")
                .font(.system(size: 46))
                .foregroundStyle(.tint)
            Text("Racha")
                .font(.largeTitle.weight(.bold))
            Text(isSignUp ? "Crie uma conta para guardar seus rachas." : "Entre para ver seus rachas.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 30)
        .padding(.bottom, 4)
    }

    /// Um campo de texto comum (nome ou e-mail), já com o teclado certo.
    private func field(
        title: String,
        text: Binding<String>,
        field: Field,
        content: UITextContentType,
        keyboard: UIKeyboardType,
        submit: SubmitLabel
    ) -> some View {
        TextField(title, text: text)
            .textContentType(content)
            .keyboardType(keyboard)
            .textInputAutocapitalization(keyboard == .emailAddress ? .never : .words)
            .autocorrectionDisabled(keyboard == .emailAddress)
            .focused($focusedField, equals: field)
            .submitLabel(submit)
            .onSubmit(advance)
            .padding(16)
    }

    /// Um campo de senha, que esconde o que é digitado.
    private func secureField(
        title: String,
        text: Binding<String>,
        field: Field,
        content: UITextContentType,
        submit: SubmitLabel
    ) -> some View {
        SecureField(title, text: text)
            .textContentType(content)
            .focused($focusedField, equals: field)
            .submitLabel(submit)
            .onSubmit(advance)
            .padding(16)
    }

    // MARK: - Ações

    /// Botão "próximo" do teclado: pula para o campo seguinte e, no último,
    /// envia o formulário.
    private func advance() {
        switch focusedField {
        case .name: focusedField = .email
        case .email: focusedField = .password
        case .password: focusedField = isSignUp ? .confirmation : nil
        default: focusedField = nil
        }
        if focusedField == nil { submit() }
    }

    /// Botão "Entrar"/"Criar conta": chama o cadastro ou o login e mostra o
    /// erro, se houver.
    private func submit() {
        focusedField = nil
        withAnimation(.snappy) {
            errorMessage = isSignUp ? signUp() : signIn()
        }
    }

    /// Cadastro: valida nome, e-mail, se o e-mail já existe, senha com 6+
    /// caracteres e a confirmação. Se tudo estiver certo, cria a conta e já
    /// entra. Devolve a mensagem de erro, ou nil quando dá certo.
    private func signUp() -> String? {
        let trimmedName = name.trimmedText
        let key = Account.key(for: email)

        if trimmedName.isEmpty {
            return String(localized: "Digite seu nome.")
        }
        if !isValidEmail(key) {
            return String(localized: "Digite um e-mail válido.")
        }
        if accounts.contains(where: { $0.emailKey == key }) {
            return String(localized: "Já existe uma conta com esse e-mail.")
        }
        if password.count < 6 {
            return String(localized: "A senha precisa de pelo menos 6 caracteres.")
        }
        if password != confirmation {
            return String(localized: "As senhas não são iguais.")
        }

        let account = Account(
            name: trimmedName,
            email: email.trimmedText,
            password: password
        )
        context.insert(account)
        session.signIn(as: account)
        return nil
    }

    /// Login: procura a conta pelo e-mail e confere a senha. Devolve a
    /// mensagem de erro, ou nil quando dá certo.
    private func signIn() -> String? {
        let key = Account.key(for: email)

        if key.isEmpty || password.isEmpty {
            return String(localized: "Preencha o e-mail e a senha.")
        }
        guard let account = accounts.first(where: { $0.emailKey == key }),
              account.matches(password: password) else {
            // A mesma mensagem para e-mail inexistente e senha errada, para
            // ninguém usar o login para descobrir quais e-mails têm conta.
            return String(localized: "E-mail ou senha incorretos.")
        }

        session.signIn(as: account)
        return nil
    }

    /// Checagem simples de e-mail: tem algo antes do "@" e um domínio com
    /// ponto depois dele.
    private func isValidEmail(_ candidate: String) -> Bool {
        guard let atIndex = candidate.firstIndex(of: "@"), atIndex != candidate.startIndex else { return false }
        let domain = candidate[candidate.index(after: atIndex)...]
        return domain.contains(".")
            && !domain.hasPrefix(".")
            && !domain.hasSuffix(".")
            && !domain.contains("@")
    }
}
