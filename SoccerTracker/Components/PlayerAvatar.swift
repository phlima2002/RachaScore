import SwiftUI
import UIKit

/// Foto redonda do jogador. Sem foto, mostra as iniciais sobre a cor do time —
/// assim a lista continua fácil de ler mesmo antes de alguém tirar as fotos.
struct PlayerAvatar: View {
    let player: Player
    var size: CGFloat = 32

    var body: some View {
        Group {
            if let data = player.photoData, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    Circle().fill(player.team?.color ?? Color(UIColor(hex: 0x636366)))
                    Text(player.name.initials)
                        .font(.system(size: size * 0.38, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                        .minimumScaleFactor(0.5)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
        .overlay {
            Circle().strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.75)
        }
        .accessibilityHidden(true)
    }
}

extension String {
    /// Iniciais de um nome, para o avatar sem foto.
    /// "João Pedro Silva" → "JS"; "Bia" → "B".
    var initials: String {
        let parts = split(separator: " ").filter { !$0.isEmpty }
        guard let first = parts.first?.first else { return "?" }
        if parts.count > 1, let last = parts.last?.first {
            return String(first).uppercased() + String(last).uppercased()
        }
        return String(first).uppercased()
    }
}

extension UIImage {
    /// Reduz a foto para no máximo `maxSide` pontos no lado maior e devolve
    /// em JPEG. Uma foto da câmera tem vários MB; o avatar não precisa disso.
    func avatarJPEGData(maxSide: CGFloat = 512, quality: CGFloat = 0.8) -> Data? {
        let longest = max(size.width, size.height)
        let scale = min(1, maxSide / longest)
        let target = CGSize(width: size.width * scale, height: size.height * scale)

        let format = UIGraphicsImageRendererFormat.default()
        format.scale = 1
        let resized = UIGraphicsImageRenderer(size: target, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: target))
        }
        return resized.jpegData(compressionQuality: quality)
    }
}
