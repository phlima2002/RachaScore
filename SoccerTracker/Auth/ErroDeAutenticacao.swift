import FirebaseAuth
import Foundation

/// Os erros do Firebase traduzidos para frases que fazem sentido na tela.
///
/// O Firebase devolve erros em inglês e cheios de detalhe técnico. Aqui eles
/// viram as mesmas mensagens curtas que o app já usava quando a conta era
/// local, para a tela de login não mudar de linguagem.
struct ErroDeAutenticacao: LocalizedError {
    let errorDescription: String?

    init(_ erro: Error) {
        let nsErro = erro as NSError

        // Os números são os códigos do Firebase Auth. Uso os números em vez
        // dos nomes da biblioteca porque eles não mudam entre versões do SDK,
        // enquanto os tipos em Swift já mudaram algumas vezes.
        switch nsErro.code {
        case 17008:
            errorDescription = String(localized: "Digite um e-mail válido.")
        case 17007:
            errorDescription = String(localized: "Já existe uma conta com esse e-mail.")
        case 17026:
            errorDescription = String(localized: "A senha precisa de pelo menos 6 caracteres.")
        case 17009, 17011, 17004:
            // Senha errada, e-mail não cadastrado e credencial inválida dão a
            // mesma resposta, para ninguém usar a tela de login para descobrir
            // quais e-mails têm conta.
            errorDescription = String(localized: "E-mail ou senha incorretos.")
        case 17020:
            errorDescription = String(localized: "Sem conexão. Verifique a internet e tente de novo.")
        case 17010:
            errorDescription = String(localized: "Muitas tentativas seguidas. Espere um pouco e tente de novo.")
        case 17005:
            errorDescription = String(localized: "Esta conta foi desativada.")
        case 17995:
            errorDescription = String(localized: "O login por e-mail e senha não está habilitado no servidor.")
        default:
            errorDescription = String(localized: "Não deu para completar. Tente de novo em instantes.")
        }
    }
}
