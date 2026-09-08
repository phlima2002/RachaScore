import Foundation

/// "1 gol" / "3 gols".
///
/// O app é só em português, então plural aqui é a regra simples da língua:
/// 1 fica no singular, qualquer outro número vai para o plural.
func pluralized(_ count: Int, _ singular: String, _ plural: String) -> String {
    "\(count) \(count == 1 ? singular : plural)"
}
