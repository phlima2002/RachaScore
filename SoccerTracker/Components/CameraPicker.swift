import SwiftUI
import UIKit

/// A câmera do iPhone, embrulhada para o SwiftUI.
///
/// O SwiftUI tem o `PhotosPicker` para a galeria, mas não tem uma view
/// própria de câmera — por isso esta ponte com o `UIImagePickerController`.
/// Usa a câmera frontal por padrão, que é o jeito comum de tirar foto de
/// alguém que está do lado ou de si mesmo.
struct CameraPicker: UIViewControllerRepresentable {
    @Environment(\.dismiss) private var dismiss
    let onCapture: (UIImage) -> Void

    /// O simulador não tem câmera; nele só a galeria funciona.
    static var isAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    /// Cria e configura a câmera do UIKit.
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        if UIImagePickerController.isCameraDeviceAvailable(.front) {
            picker.cameraDevice = .front
        }
        picker.allowsEditing = true   // recorte quadrado, já no formato do avatar
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    /// O "coordenador" recebe os avisos da câmera (foto tirada ou cancelado).
    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        private let parent: CameraPicker

        init(_ parent: CameraPicker) { self.parent = parent }

        /// Foto tirada: pega a versão recortada (ou a original) e devolve.
        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            let image = (info[.editedImage] ?? info[.originalImage]) as? UIImage
            if let image { parent.onCapture(image) }
            parent.dismiss()
        }

        /// A pessoa cancelou: só fecha a câmera.
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
