import SwiftUI
import PhotosUI
import AVFoundation

/// Um jogador: foto, nome e o que ele fez no racha.
///
/// A foto tem duas entradas — tirar na hora pela câmera ou escolher da
/// galeria. A galeria usa o `PhotosPicker`, que não pede permissão (o sistema
/// só entrega a foto escolhida); a câmera pede, com o texto que está em
/// `NSCameraUsageDescription` nas configurações do projeto.
///
/// A foto não vai junto com o resto do jogador: ela fica num documento só
/// dela, em `photos/{jogador}`. Assim trocar uma foto não reenvia o time
/// inteiro, e o documento do time continua leve.
struct PlayerDetailView: View {
    @Environment(RachaStore.self) private var loja
    @Bindable var player: Player

    @State private var showingCamera = false
    @State private var galleryItem: PhotosPickerItem?
    @State private var isLoadingPhoto = false
    /// Aviso de sucesso ou erro no topo da tela.
    @State private var aviso: Aviso?
    /// A câmera está sem permissão: mostra o alerta com o atalho para os Ajustes.
    @State private var cameraSemPermissao = false

    var body: some View {
        Form {
            Section {
                VStack(spacing: Espaco.l) {
                    PlayerAvatar(player: player, size: 120)
                        .overlay {
                            if isLoadingPhoto {
                                ProgressView()
                                    .frame(width: 120, height: 120)
                                    .background(.ultraThinMaterial, in: Circle())
                            }
                        }

                    // Um embaixo do outro nos tamanhos de acessibilidade.
                    LinhaAdaptavel(espacamento: Espaco.m) {
                        Button {
                            Task { await abrirCamera() }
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
                        Button(role: .destructive) {
                            withAnimation { loja.salvarFoto(nil, de: player) }
                            aviso = .sucesso(String(localized: "Foto removida"))
                        } label: {
                            Text("Remover foto")
                                .padding(.horizontal, Espaco.m)
                                .frame(minHeight: areaMinimaDeToque)
                                .contentShape(Rectangle())
                        }
                        .font(.subheadline)
                        .buttonStyle(.borderless)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, Espaco.s)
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
        // O jogador é gravado dentro do documento do time, então mudar o nome
        // dele é salvar o time. A loja espera a pessoa parar de digitar.
        .onChange(of: player.name) { _, _ in
            if let time = player.team { loja.salvar(time) }
        }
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
        .alert("Câmera sem permissão", isPresented: $cameraSemPermissao) {
            Button("Abrir Ajustes") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            Button("Cancelar", role: .cancel) { }
        } message: {
            Text("Para tirar a foto, permita o acesso à câmera em Ajustes > RachaScore. Se preferir, use a Galeria.")
        }
        .aviso($aviso)
    }

    /// Abre a câmera conferindo a permissão antes. Se a pessoa já negou o
    /// acesso, explica o que aconteceu e oferece abrir os Ajustes, em vez de
    /// mostrar uma tela preta sem explicação.
    @MainActor
    private func abrirCamera() async {
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            showingCamera = true
        case .notDetermined:
            if await AVCaptureDevice.requestAccess(for: .video) {
                showingCamera = true
            } else {
                aviso = .erro(String(localized: "Sem acesso à câmera. Use a Galeria."))
            }
        default:
            cameraSemPermissao = true
        }
    }

    /// Reduz a foto e manda para o servidor.
    private func setPhoto(_ image: UIImage) {
        withAnimation { loja.salvarFoto(image.avatarJPEGData(), de: player) }
        aviso = .sucesso(String(localized: "Foto atualizada"))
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
        } else {
            // Antes, uma foto que não carregava simplesmente não aparecia.
            aviso = .erro(String(localized: "Não deu para carregar essa foto. Tente outra."))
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
