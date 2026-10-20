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
    /// Enquanto a senha é protegida (leva um instante), o botão mostra que
    /// está carregando e ignora toques repetidos.
    @State private var isWorking = false
    @FocusState private var focusedField: Field?

    private var isSignUp: Bool { mode == .signUp }

    var body: some View {
        ScrollView {
            VStack(spacing: Espaco.xl) {
                header

                VStack(spacing: 0) {
                    if isSignUp {
                        field(
                            title: String(localized: "Nome"),
                            placeholder: String(localized: "Seu nome"),
                            text: $name,
                            field: .name,
                            content: .name,
                            keyboard: .default,
                            submit: .next
                        )
                        Divider().padding(.leading, Espaco.l)
                    }

                    field(
                        title: String(localized: "E-mail"),
                        placeholder: "nome@exemplo.com",
                        text: $email,
                        field: .email,
                        content: .emailAddress,
                        keyboard: .emailAddress,
                        submit: .next
                    )
                    Divider().padding(.leading, Espaco.l)

                    secureField(
                        title: String(localized: "Senha"),
                        placeholder: isSignUp ? String(localized: "Mínimo de 6 caracteres") : String(localized: "Sua senha"),
                        text: $password,
                        field: .password,
                        content: isSignUp ? .newPassword : .password,
                        submit: isSignUp ? .next : .go
                    )

                    if isSignUp {
                        Divider().padding(.leading, Espaco.l)
                        secureField(
                            title: String(localized: "Confirmar senha"),
                            placeholder: String(localized: "Repita a senha"),
                            text: $confirmation,
                            field: .confirmation,
                            content: .newPassword,
                            submit: .go
                        )
                    }
                }
                .background(Color(.secondarySystemGroupedBackground),
                            in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                .overlay {
                    // Estado de erro: o cartão dos campos ganha borda vermelha.
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .strokeBorder(Color.erro, lineWidth: errorMessage == nil ? 0 : 1.5)
                }

                if let errorMessage {
                    Label(errorMessage, systemImage: "exclamationmark.triangle.fill")
                        .font(.footnote)
                        .foregroundStyle(Color.erro)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .transition(.opacity)
                }

                Button(action: submit) {
                    Text(isSignUp ? "Criar conta" : "Entrar")
                }
                .buttonStyle(.principal(carregando: isWorking))
                .accessibilityLabel(isWorking ? String(localized: "Aguarde") : (isSignUp ? String(localized: "Criar conta") : String(localized: "Entrar")))

                Button {
                    withAnimation(.snappy) {
                        mode = isSignUp ? .signIn : .signUp
                        errorMessage = nil
                        password = ""
                        confirmation = ""
                    }
                } label: {
                    Text(isSignUp ? "Já tem conta? Entrar" : "Ainda não tem conta? Criar")
                        .font(.footnote.weight(.semibold))
                        // Área de toque mínima de 44 pt, mesmo sendo um link
                        // de texto pequeno.
                        .frame(minWidth: areaMinimaDeToque, minHeight: areaMinimaDeToque)
                        .contentShape(Rectangle())
                }

                Text("Sua conta fica só neste celular. Nada é enviado para lugar nenhum.")
                    .font(.caption2)
                    .foregroundStyle(Color.textoSecundario)
                    .multilineTextAlignment(.center)
                    .padding(.top, Espaco.xs)
            }
            .padding(Espaco.xl)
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
        VStack(spacing: Espaco.m) {
            Image(systemName: "soccerball")
                .font(.system(size: 46))
                .foregroundStyle(.tint)
            Text("RachaScore")
                .font(.largeTitle.weight(.bold))
            Text(isSignUp ? "Crie uma conta para guardar seus rachas." : "Entre para ver seus rachas.")
                .font(.subheadline)
                .foregroundStyle(Color.textoSecundario)
                .multilineTextAlignment(.center)
        }
        .padding(.top, Espaco.xxl)
        .padding(.bottom, Espaco.xs)
    }

    /// Um campo de texto comum (nome ou e-mail), já com o teclado certo.
    /// O rótulo fica sempre visível acima do campo; o placeholder é só um
    /// exemplo do que digitar.
    private func field(
        title: String,
        placeholder: String,
        text: Binding<String>,
        field: Field,
        content: UITextContentType,
        keyboard: UIKeyboardType,
        submit: SubmitLabel
    ) -> some View {
        rotulado(title, field: field) {
            TextField(title, text: text, prompt: Text(placeholder))
                .textContentType(content)
                .keyboardType(keyboard)
                .textInputAutocapitalization(keyboard == .emailAddress ? .never : .words)
                .autocorrectionDisabled(keyboard == .emailAddress)
                .focused($focusedField, equals: field)
                .submitLabel(submit)
                .onSubmit(advance)
        }
    }

    /// Rótulo visível + campo. No campo em foco, o rótulo fica verde e aparece
    /// uma barra verde à esquerda (estado "em foco").
    private func rotulado<Campo: View>(_ title: String, field: Field, @ViewBuilder campo: () -> Campo) -> some View {
        let emFoco = focusedField == field
        return VStack(alignment: .leading, spacing: Espaco.xs) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(emFoco ? Color.destaque : Color.textoSecundario)
                .accessibilityHidden(true) // o próprio campo já lê o rótulo
            campo()
                .frame(minHeight: areaMinimaDeToque - Espaco.l)
        }
        .padding(.horizontal, Espaco.l)
        .padding(.vertical, Espaco.m)
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(Color.destaque)
                .frame(width: 3)
                .opacity(emFoco ? 1 : 0)
        }
        .contentShape(Rectangle())
        .onTapGesture { focusedField = field }
        .animation(.snappy(duration: 0.15), value: emFoco)
    }

    /// Um campo de senha, que esconde o que é digitado.
    private func secureField(
        title: String,
        placeholder: String,
        text: Binding<String>,
        field: Field,
        content: UITextContentType,
        submit: SubmitLabel
    ) -> some View {
        rotulado(title, field: field) {
            SecureField(title, text: text, prompt: Text(placeholder))
                .textContentType(content)
                .focused($focusedField, equals: field)
                .submitLabel(submit)
                .onSubmit(advance)
        }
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
        guard !isWorking else { return }
        isWorking = true
        Task {
            let erro: String?
            if isSignUp {
                erro = await signUp()
            } else {
                erro = await signIn()
            }
            withAnimation(.snappy) { errorMessage = erro }
            isWorking = false
        }
    }

    ///Cadastro valida nome, email, senha, se algo der erro, mostra mensagem correspondente
    private func signUp() async -> String? {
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

        // O hash da senha (60.000 repetições) é calculado fora da linha
        // principal, para a tela não travar enquanto o botão mostra o spinner.
        let salt = PasswordHasher.makeSalt()
        let senha = password
        let hash = await Task.detached { PasswordHasher.hash(senha, salt: salt) }.value

        let account = Account(
            name: trimmedName,
            email: email.trimmedText,
            salt: salt,
            hash: hash
        )
        context.insert(account)
        session.signIn(as: account)
        return nil
    }

    /// Login: procura a conta pelo e-mail e confere a senha. Devolve a
    /// mensagem de erro, ou nil quando dá certo.
    private func signIn() async -> String? {
        let key = Account.key(for: email)

        if key.isEmpty || password.isEmpty {
            return String(localized: "Preencha o e-mail e a senha.")
        }
        let conta = accounts.first(where: { $0.emailKey == key })
        var senhaConfere = false
        if let conta {
            // Conferência da senha fora da linha principal (mesmo motivo do cadastro).
            let senha = password, salt = conta.passwordSalt, esperado = conta.passwordHash
            senhaConfere = await Task.detached {
                PasswordHasher.verify(senha, salt: salt, expected: esperado)
            }.value
        }
        guard let account = conta, senhaConfere else {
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
