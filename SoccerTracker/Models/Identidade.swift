import Foundation

// Igualdade e hash dos objetos do app.
//
// Dois objetos são "o mesmo" quando têm o mesmo `id` — que é também o nome do
// documento no Firestore. Não é o endereço na memória: a `RachaStore` já
// reaproveita os objetos que estão na tela, mas comparar pelo id deixa o app
// certo mesmo se um dia um racha for montado de novo a partir do servidor.
//
// Quem precisa disso é a própria navegação do SwiftUI: o
// `navigationDestination(item:)` exige `Hashable` para saber qual tela está
// aberta. Antes isso vinha de graça do banco local; agora os modelos são
// classes comuns, então fica escrito aqui.

extension Racha: Hashable {
    static func == (lhs: Racha, rhs: Racha) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

extension Team: Hashable {
    static func == (lhs: Team, rhs: Team) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

extension Player: Hashable {
    static func == (lhs: Player, rhs: Player) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

extension Match: Hashable {
    static func == (lhs: Match, rhs: Match) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

extension Goal: Hashable {
    static func == (lhs: Goal, rhs: Goal) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}
