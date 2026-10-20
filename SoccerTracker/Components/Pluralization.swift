import Foundation

/// "1 gol" / "3 gols".
///
/// O app é só em português, então plural aqui é a regra simples da língua:
/// 1 fica no singular, qualquer outro número vai para o plural.
func pluralized(_ count: Int, _ singular: String, _ plural: String) -> String {
    "\(count) \(count == 1 ? singular : plural)"
}

/// "2 gols · 1 assist." — por extenso, em vez da sigla "2G · 1A", que
/// obrigava a pessoa a lembrar o que G e A significam.
func resumoDeGols(gols: Int, assistencias: Int) -> String {
    "\(pluralized(gols, "gol", "gols")) · \(assistencias) assist."
}
