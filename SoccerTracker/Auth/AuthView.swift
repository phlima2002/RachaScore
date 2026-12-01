import SwiftUI

/// Tela de login: entrar numa conta que já existe ou criar uma nova.
struct AuthView: View {
    @Environment(AuthSession.self) private var session

    /// Lembra se alguém já criou conta neste aparelho — serve só para abrir
    /// no modo certo: cadastro na primeira vez, login depois.
    private static let jaCriouContaKey = "jaCriouContaNesteAparelho"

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
    /// O ícone do topo cresce junto com a fonte escolhida nos Ajustes.
    @ScaledMetric(relativeTo: .largeTitle) private var tamanhoDoIcone: CGFloat = 46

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

                Text("Sua conta fica no servidor do app. A senha é guardada pelo Firebase — o app nunca vê nem salva ela.")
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
            if !UserDefaults.standard.bool(forKey: Self.jaCriouContaKey) {
                mode = .signUp
            }
        }
        .animation(.snappy, value: isSignUp)
    }

    // MARK: - Partes da tela

    private var header: some View {
        VStack(spacing: Espaco.m) {
            Image(systemName: "soccerball")
                .font(.system(size: tamanhoDoIcone))
                .foregroundStyle(.tint)
                .accessibilityHidden(true) // decorativo: o título já diz o nome do app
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
            // O erro aparece na tela e também é lido pelo VoiceOver, para quem
            // não está vendo a mensagem vermelha (WCAG 3.3.1 e 4.1.3).
            if let erro {
                UIAccessibility.post(notification: .announcement, argument: erro)
            }
            isWorking = false
        }
    }

    /// Cadastro. As checagens simples ficam aqui, para a pessoa ter resposta
    /// imediata sem gastar uma ida ao servidor; o resto (e-mail já cadastrado,
    /// por exemplo) só o Firebase sabe responder.
    private func signUp() async -> String? {
        let nomeLimpo = name.trimmedText
        let emailLimpo = email.trimmedText

        if nomeLimpo.isEmpty {
            return String(localized: "Digite seu nome.")
        }
        if !isValidEmail(emailLimpo.lowercased()) {
            return String(localized: "Digite um e-mail válido.")
        }
        if password.count < 6 {
            return String(localized: "A senha precisa de pelo menos 6 caracteres.")
        }
        if password != confirmation {
            return String(localized: "As senhas não são iguais.")
        }

        do {
            try await session.criarConta(nome: nomeLimpo, email: emailLimpo, senha: password)
            UserDefaults.standard.set(true, forKey: Self.jaCriouContaKey)
            return nil
        } catch {
            return error.localizedDescription
        }
    }

    /// Login. Quem confere a senha é o Firebase: ela sai daqui direto para
    /// ele e nunca é guardada no aparelho.
    private func signIn() async -> String? {
        let emailLimpo = email.trimmedText

        if emailLimpo.isEmpty || password.isEmpty {
            return String(localized: "Preencha o e-mail e a senha.")
        }

        do {
            try await session.entrar(email: emailLimpo, senha: password)
            return nil
        } catch {
            return error.localizedDescription
        }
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
