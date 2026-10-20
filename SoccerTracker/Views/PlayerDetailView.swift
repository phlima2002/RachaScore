import SwiftUI
import SwiftData
import PhotosUI

/// Um jogador: foto, nome e o que ele fez no racha.
///
/// A foto tem duas entradas — tirar na hora pela câmera ou escolher da
/// galeria. A galeria usa o `PhotosPicker`, que não pede permissão (o sistema
/// só entrega a foto escolhida); a câmera pede, com o texto que está em
/// `NSCameraUsageDescription` nas configurações do projeto.
struct PlayerDetailView: View {
    @Bindable var player: Player

    @State private var showingCamera = false
    @State private var galleryItem: PhotosPickerItem?
    @State private var isLoadingPhoto = false

    var body: some View {
        Form {
            Section {
                VStack(spacing: 14) {
                    PlayerAvatar(player: player, size: 120)
                        .overlay {
                            if isLoadingPhoto {
                                ProgressView()
                                    .frame(width: 120, height: 120)
                                    .background(.ultraThinMaterial, in: Circle())
                            }
                        }

                    HStack(spacing: 10) {
                        Button {
                            showingCamera = true
                        } label: {
                            Label("Tirar foto", systemImage: "camera.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .disabled(!CameraPicker.isAvailable)

                        PhotosPicker(selection: $galleryItem, matching: .images) {
                            Label("Galeria", systemImage: "photo.on.rectangle")
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)

                    if player.photoData != nil {
                        Button("Remover foto", role: .destructive) {
                            withAnimation { player.photoData = nil }
                        }
                        .font(.subheadline)
                        .buttonStyle(.borderless)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .listRowBackground(Color.clear)
            } footer: {
                if !CameraPicker.isAvailable {
                    Text("Este aparelho não tem câmera (o simulador, por exemplo). Use a galeria.")
                        .frame(maxWidth: .infinity, alignment: .center)
                }
            }

            Section("Nome") {
                TextField("Nome do jogador", text: $player.name)
                    .textInputAutocapitalization(.words)
            }

            Section("No racha") {
                LabeledContent("Time") {
                    TeamBadge(team: player.team)
                }
                LabeledContent("Gols", value: "\(player.goalCount)")
                LabeledContent("Assistências", value: "\(player.assistCount)")
                if player.ownGoalCount > 0 {
                    LabeledContent("Gols contra", value: "\(player.ownGoalCount)")
                }
            }
        }
        .navigationTitle(player.name)
        .navigationBarTitleDisplayMode(.inline)
        .fullScreenCover(isPresented: $showingCamera) {
            CameraPicker { image in
                setPhoto(image)
            }
            .ignoresSafeArea()
        }
        .onChange(of: galleryItem) { _, item in
            guard let item else { return }
            Task { await loadFromGallery(item) }
        }
    }

    /// Reduz a foto e salva no jogador.
    private func setPhoto(_ image: UIImage) {
        withAnimation { player.photoData = image.avatarJPEGData() }
    }

    @MainActor
    /// Carrega a foto escolhida na galeria (isso leva um instante, por isso
    /// é `async` e mostra o indicador de carregando), corta em quadrado e salva.
    private func loadFromGallery(_ item: PhotosPickerItem) async {
        isLoadingPhoto = true
        defer {
            isLoadingPhoto = false
            galleryItem = nil
        }
        if let data = try? await item.loadTransferable(type: Data.self),
           let image = UIImage(data: data) {
            setPhoto(image.squareCropped())
        }
    }
}

private extension UIImage {
    /// A galeria devolve a foto inteira; o avatar é redondo, então corta o
    /// quadrado do meio para o rosto não ficar espremido.
    func squareCropped() -> UIImage {
        let side = min(size.width, size.height)
        let origin = CGPoint(x: (size.width - side) / 2, y: (size.height - side) / 2)
        let format = UIGraphicsImageRendererFormat.default()
        format.scale = scale
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { _ in
            draw(at: CGPoint(x: -origin.x, y: -origin.y))
        }
    }
}
