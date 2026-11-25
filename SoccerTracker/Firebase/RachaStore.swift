import FirebaseFirestore
import Foundation
import Observation

/// O que a tela de "Novo racha" entrega para a loja criar um racha de uma vez.
struct RascunhoDeTime {
    var nome: String
    var cor: Int
    var jogadores: [String]
}

/// A ponte entre as telas e o back-end.
///
/// Toda a conversa com o Firestore acontece aqui: as telas só pedem ("cria
/// esse racha", "apaga essa partida") e leem `rachas`. Nenhuma view sabe o
/// nome de uma coleção ou monta um caminho.
///
/// Como os dados chegam
/// --------------------
/// Nada é buscado "uma vez". A loja fica ouvindo as coleções
/// (`addSnapshotListener`), e o Firestore avisa sempre que algo muda — tanto
/// uma gravação feita aqui quanto uma feita em outro celular. Os objetos que
/// já estão na tela são reaproveitados pelo id, e só os campos diferentes são
/// trocados; é por isso que a lista não pisca e a tela aberta não se perde
/// quando chega uma resposta do servidor.
///
/// Onde fica cada coisa
/// --------------------
///     users/{uid}/rachas/{racha}
///                        /teams/{time}      (os jogadores vão dentro)
///                        /matches/{partida} (os gols vão dentro)
///                        /photos/{jogador}  (a foto, uma por documento)
///
/// Tudo abaixo de `users/{uid}` — por isso uma única regra no Firestore
/// (`request.auth.uid == uid`) já garante que ninguém vê os rachas de outra
/// pessoa.
///
/// Offline
/// -------
/// O cache do Firestore vem ligado. Sem internet o app continua funcionando:
/// as gravações ficam guardadas no aparelho e sobem sozinhas quando a conexão
/// volta. É por isso que nenhum botão do app fica esperando o servidor.
@Observable
final class RachaStore {

    /// Os rachas da conta logada, do mais novo para o mais antigo.
    private(set) var rachas: [Racha] = []
    /// Ligado entre entrar na conta e a primeira resposta do servidor.
    private(set) var carregando = false
    /// Último problema de comunicação, em português, para a tela mostrar.
    var erro: String?

    // O Firestore é pedido na hora de usar (e não guardado numa propriedade)
    // porque ele só existe depois do `FirebaseApp.configure()`.
    @ObservationIgnored private var bd: Firestore { Firestore.firestore() }

    @ObservationIgnored private var uid: String?
    @ObservationIgnored private var ouvinteDaLista: ListenerRegistration?
    @ObservationIgnored private var ouvintes: [UUID: [ListenerRegistration]] = [:]
    @ObservationIgnored private var gravacoes: [String: Task<Void, Never>] = [:]

    /// Documentos criados agora e que ainda não voltaram num snapshot. Sem
    /// isso, uma resposta do servidor que saiu antes da criação apagaria da
    /// tela o racha que a pessoa acabou de criar.
    @ObservationIgnored private var recemCriados: Set<String> = []

    /// As fotos já recebidas, por jogador. Ficam guardadas aqui porque a
    /// resposta das fotos pode chegar antes da dos times — aí a foto é
    /// colocada assim que o jogador aparece.
    @ObservationIgnored private var fotos: [UUID: Data] = [:]

    // MARK: - Sessão

    /// Começa a ouvir os rachas da conta. Chamar de novo com o mesmo UID não
    /// faz nada, então pode ser chamado sempre que a tela aparecer.
    func entrar(_ novoUID: String) {
        guard uid != novoUID else { return }
        sair()
        uid = novoUID
        carregando = true
        ouvinteDaLista = rachasRef?.addSnapshotListener { [weak self] snapshot, falha in
            self?.aplicarLista(snapshot, falha)
        }
    }

    /// Desliga tudo e limpa a memória — ao sair da conta, nada de um usuário
    /// pode sobrar na tela do próximo.
    func sair() {
        ouvinteDaLista?.remove()
        ouvinteDaLista = nil
        for registros in ouvintes.values {
            registros.forEach { $0.remove() }
        }
        ouvintes.removeAll()
        gravacoes.values.forEach { $0.cancel() }
        gravacoes.removeAll()
        recemCriados.removeAll()
        fotos.removeAll()
        rachas = []
        uid = nil
        carregando = false
        erro = nil
    }

    // MARK: - Caminhos

    private var rachasRef: CollectionReference? {
        guard let uid else { return nil }
        return bd.collection("users").document(uid).collection("rachas")
    }

    private func rachaRef(_ racha: Racha) -> DocumentReference? {
        rachasRef?.document(racha.id.uuidString)
    }

    private func timesRef(_ racha: Racha) -> CollectionReference? {
        rachaRef(racha)?.collection("teams")
    }

    private func partidasRef(_ racha: Racha) -> CollectionReference? {
        rachaRef(racha)?.collection("matches")
    }

    private func fotosRef(_ racha: Racha) -> CollectionReference? {
        rachaRef(racha)?.collection("photos")
    }

    // MARK: - Chegada dos dados

    private func aplicarLista(_ snapshot: QuerySnapshot?, _ falha: Error?) {
        carregando = false
        if let falha { erro = mensagem(falha); return }
        guard let snapshot else { return }
        erro = nil

        var atuais: [Racha] = []
        for documento in snapshot.documents {
            guard let identificador = UUID(uuidString: documento.documentID) else { continue }
            recemCriados.remove(documento.reference.path)
            let racha = rachas.first { $0.id == identificador }
                ?? Racha(id: identificador, name: "", ownerID: uid)
            racha.aplicar(documento.data())
            atuais.append(racha)
        }

        // Um racha que sumiu do servidor sai da tela — a não ser que seja um
        // que acabou de ser criado aqui e ainda está a caminho.
        for racha in rachas where !atuais.contains(where: { $0.id == racha.id }) {
            if let caminho = rachaRef(racha)?.path, recemCriados.contains(caminho) {
                atuais.append(racha)
            } else {
                desligarOuvintes(racha)
            }
        }

        rachas = atuais.sorted { $0.date > $1.date }
        rachas.forEach(ligarOuvintes)
    }

    /// Passa a ouvir os times, as partidas e as fotos de um racha.
    private func ligarOuvintes(_ racha: Racha) {
        guard ouvintes[racha.id] == nil else { return }
        var registros: [ListenerRegistration] = []

        if let referencia = timesRef(racha) {
            registros.append(referencia.addSnapshotListener { [weak self, weak racha] snapshot, falha in
                guard let self, let racha else { return }
                self.aplicarTimes(snapshot, falha, em: racha)
            })
        }
        if let referencia = partidasRef(racha) {
            registros.append(referencia.addSnapshotListener { [weak self, weak racha] snapshot, falha in
                guard let self, let racha else { return }
                self.aplicarPartidas(snapshot, falha, em: racha)
            })
        }
        if let referencia = fotosRef(racha) {
            registros.append(referencia.addSnapshotListener { [weak self, weak racha] snapshot, falha in
                guard let self, let racha else { return }
                self.aplicarFotos(snapshot, falha, em: racha)
            })
        }

        ouvintes[racha.id] = registros
    }

    private func desligarOuvintes(_ racha: Racha) {
        ouvintes[racha.id]?.forEach { $0.remove() }
        ouvintes[racha.id] = nil
    }

    private func aplicarTimes(_ snapshot: QuerySnapshot?, _ falha: Error?, em racha: Racha) {
        if let falha { erro = mensagem(falha); return }
        guard let snapshot else { return }

        var atuais: [Team] = []
        for documento in snapshot.documents {
            guard let identificador = UUID(uuidString: documento.documentID) else { continue }
            recemCriados.remove(documento.reference.path)
            let time = racha.teams.first { $0.id == identificador }
                ?? Team(id: identificador, name: "")
            time.racha = racha
            time.aplicar(documento.data())
            atuais.append(time)
        }
        for time in racha.teams where !atuais.contains(where: { $0.id == time.id }) {
            if let caminho = timesRef(racha)?.document(time.id.uuidString).path,
               recemCriados.contains(caminho) {
                atuais.append(time)
            }
        }

        racha.teams = atuais.sorted { $0.createdAt < $1.createdAt }
        colocarFotos(em: racha)
    }

    private func aplicarPartidas(_ snapshot: QuerySnapshot?, _ falha: Error?, em racha: Racha) {
        if let falha { erro = mensagem(falha); return }
        guard let snapshot else { return }

        var atuais: [Match] = []
        for documento in snapshot.documents {
            guard let identificador = UUID(uuidString: documento.documentID) else { continue }
            recemCriados.remove(documento.reference.path)
            let partida = racha.matches.first { $0.id == identificador }
                ?? Match(id: identificador, homeTeam: nil, awayTeam: nil, goalLimit: racha.goalLimit, lengthMinutes: racha.lengthMinutes)
            partida.racha = racha
            partida.aplicar(documento.data())
            atuais.append(partida)
        }
        for partida in racha.matches where !atuais.contains(where: { $0.id == partida.id }) {
            if let caminho = partidasRef(racha)?.document(partida.id.uuidString).path,
               recemCriados.contains(caminho) {
                atuais.append(partida)
            }
        }

        racha.matches = atuais.sorted { $0.date > $1.date }
    }

    private func aplicarFotos(_ snapshot: QuerySnapshot?, _ falha: Error?, em racha: Racha) {
        if let falha { erro = mensagem(falha); return }
        guard let snapshot else { return }

        for documento in snapshot.documents {
            guard let identificador = UUID(uuidString: documento.documentID) else { continue }
            fotos[identificador] = documento.data()["data"] as? Data
        }
        for mudanca in snapshot.documentChanges where mudanca.type == .removed {
            if let identificador = UUID(uuidString: mudanca.document.documentID) {
                fotos[identificador] = nil
            }
        }
        colocarFotos(em: racha)
    }

    /// Dá a cada jogador a foto que já chegou (ou tira, se foi removida).
    private func colocarFotos(em racha: Racha) {
        for jogador in racha.allPlayers where jogador.photoData != fotos[jogador.id] {
            jogador.photoData = fotos[jogador.id]
        }
    }

    // MARK: - Racha

    /// Cria o racha e os times numa gravação só, e já devolve o objeto para a
    /// tela poder abrir o racha na hora — sem esperar o servidor.
    @discardableResult
    func criarRacha(
        nome: String,
        dono: String?,
        local: String,
        limiteGols: Int,
        duracaoMinutos: Int,
        times: [RascunhoDeTime]
    ) -> Racha? {
        guard let colecao = rachasRef else { return nil }

        let racha = Racha(
            name: nome,
            ownerID: dono,
            venue: local,
            goalLimit: limiteGols,
            lengthMinutes: duracaoMinutos
        )
        let referencia = colecao.document(racha.id.uuidString)
        let lote = bd.batch()
        lote.setData(racha.camposFirestore, forDocument: referencia)
        recemCriados.insert(referencia.path)

        var criados: [Team] = []
        for (posicao, rascunho) in times.enumerated() {
            // Um milissegundo entre um time e outro mantém a ordem em que
            // foram montados no formulário.
            let time = Team(
                name: rascunho.nome,
                colorIndex: rascunho.cor,
                createdAt: Date().addingTimeInterval(Double(posicao) / 1000)
            )
            time.racha = racha
            time.players = rascunho.jogadores.map { nomeDoJogador in
                let jogador = Player(name: nomeDoJogador)
                jogador.team = time
                return jogador
            }
            criados.append(time)

            let referenciaDoTime = referencia.collection("teams").document(time.id.uuidString)
            lote.setData(time.camposFirestore, forDocument: referenciaDoTime)
            recemCriados.insert(referenciaDoTime.path)
        }
        racha.teams = criados

        rachas.insert(racha, at: 0)
        ligarOuvintes(racha)
        enviar(lote)
        return racha
    }

    /// Salva as informações do racha (nome, local, regras).
    func salvar(_ racha: Racha) {
        guard let referencia = rachaRef(racha) else { return }
        let campos = racha.camposFirestore
        agendar("racha-\(racha.id)") { try await referencia.setData(campos) }
    }

    /// Apaga o racha inteiro: times, partidas, fotos e o documento dele.
    func apagar(_ racha: Racha) {
        guard let referencia = rachaRef(racha) else { return }
        desligarOuvintes(racha)
        rachas.removeAll { $0.id == racha.id }

        Task { [weak self] in
            guard let self else { return }
            do {
                for subcolecao in ["teams", "matches", "photos"] {
                    let documentos = try await referencia.collection(subcolecao).getDocuments()
                    guard !documentos.documents.isEmpty else { continue }
                    let lote = self.bd.batch()
                    documentos.documents.forEach { lote.deleteDocument($0.reference) }
                    try await lote.commit()
                }
                try await referencia.delete()
            } catch {
                self.erro = self.mensagem(error)
            }
        }
    }

    // MARK: - Time e jogadores

    /// Salva o time (e, com ele, a lista de jogadores).
    func salvar(_ time: Team) {
        guard let racha = time.racha,
              let referencia = timesRef(racha)?.document(time.id.uuidString) else { return }
        let campos = time.camposFirestore
        agendar("time-\(time.id)") { try await referencia.setData(campos) }
    }

    /// Acrescenta um time a um racha que já existe — alguém chegou com gente
    /// suficiente para um terceiro time, por exemplo.
    @discardableResult
    func adicionarTime(nome: String, cor: Int, em racha: Racha) -> Team {
        let time = Team(name: nome, colorIndex: cor)
        time.racha = racha
        racha.teams.append(time)

        if let referencia = timesRef(racha)?.document(time.id.uuidString) {
            recemCriados.insert(referencia.path)
            referencia.setData(time.camposFirestore) { [weak self] falha in
                if let falha { self?.erro = self?.mensagem(falha) }
            }
        }
        return time
    }

    /// Tira um time do racha. As partidas em que ele jogou vão junto: sem um
    /// dos lados elas não querem dizer mais nada, e deixá-las só sujaria a
    /// classificação com um adversário que não existe.
    func apagar(_ time: Team) {
        guard let racha = time.racha else { return }

        for partida in racha.matches where partida.homeTeamID == time.id || partida.awayTeamID == time.id {
            apagar(partida)
        }
        for jogador in time.players {
            apagarFoto(de: jogador, em: racha)
        }

        racha.teams.removeAll { $0.id == time.id }
        timesRef(racha)?.document(time.id.uuidString).delete()
    }

    @discardableResult
    func adicionarJogador(_ nome: String, em time: Team) -> Player {
        let jogador = Player(name: nome)
        jogador.team = time
        time.players.append(jogador)
        salvar(time)
        return jogador
    }

    /// Tira o jogador do time e, junto, os gols e as assistências dele — senão
    /// o placar das partidas ficaria apontando para alguém que não existe mais.
    func apagar(_ jogador: Player, de time: Team) {
        time.players.removeAll { $0.id == jogador.id }

        var partidasMexidas: [Match] = []
        if let racha = time.racha {
            for partida in racha.matches {
                let tinhaGol = partida.goals.contains { $0.scorerID == jogador.id }
                let tinhaAssistencia = partida.goals.contains { $0.assisterID == jogador.id }
                guard tinhaGol || tinhaAssistencia else { continue }
                partida.goals.removeAll { $0.scorerID == jogador.id }
                for gol in partida.goals where gol.assisterID == jogador.id {
                    gol.assisterID = nil
                }
                partidasMexidas.append(partida)
            }
            apagarFoto(de: jogador, em: racha)
        }

        salvar(time)
        partidasMexidas.forEach { salvar($0) }
    }

    /// Guarda (ou tira) a foto do jogador, no documento só dela.
    func salvarFoto(_ dados: Data?, de jogador: Player) {
        guard let racha = jogador.racha,
              let referencia = fotosRef(racha)?.document(jogador.id.uuidString) else { return }
        jogador.photoData = dados
        fotos[jogador.id] = dados
        agendar("foto-\(jogador.id)") {
            if let dados {
                try await referencia.setData(["data": dados])
            } else {
                try await referencia.delete()
            }
        }
    }

    private func apagarFoto(de jogador: Player, em racha: Racha) {
        fotos[jogador.id] = nil
        guard let referencia = fotosRef(racha)?.document(jogador.id.uuidString) else { return }
        referencia.delete()
    }

    // MARK: - Partida e gols

    @discardableResult
    func criarPartida(
        em racha: Racha,
        mandante: Team,
        visitante: Team,
        limiteGols: Int,
        duracaoMinutos: Int
    ) -> Match {
        let partida = Match(
            homeTeam: mandante,
            awayTeam: visitante,
            goalLimit: limiteGols,
            lengthMinutes: duracaoMinutos
        )
        partida.racha = racha
        racha.matches.insert(partida, at: 0)

        if let referencia = partidasRef(racha)?.document(partida.id.uuidString) {
            recemCriados.insert(referencia.path)
            referencia.setData(partida.camposFirestore) { [weak self] falha in
                if let falha { self?.erro = self?.mensagem(falha) }
            }
        }
        return partida
    }

    /// Salva a partida inteira — placar, cronômetro, situação e os gols.
    func salvar(_ partida: Match) {
        guard let racha = partida.racha,
              let referencia = partidasRef(racha)?.document(partida.id.uuidString) else { return }
        let campos = partida.camposFirestore
        agendar("partida-\(partida.id)") { try await referencia.setData(campos) }
    }

    func apagar(_ partida: Match) {
        guard let racha = partida.racha else { return }
        racha.matches.removeAll { $0.id == partida.id }
        partidasRef(racha)?.document(partida.id.uuidString).delete()
    }

    /// Registra um gol. O gol vai dentro do documento da partida, então o que
    /// é salvo é a partida.
    func adicionar(_ gol: Goal, em partida: Match) {
        gol.match = partida
        partida.goals.append(gol)
        salvar(partida)
    }

    func apagar(_ gol: Goal, de partida: Match) {
        partida.goals.removeAll { $0.id == gol.id }
        salvar(partida)
    }

    // MARK: - Gravação

    /// Agenda uma gravação daqui a pouco, cancelando a anterior da mesma
    /// chave. Enquanto alguém digita o nome de um time, isso transforma uma
    /// gravação por letra em uma só, quando a pessoa para de digitar.
    private func agendar(_ chave: String, _ acao: @escaping () async throws -> Void) {
        gravacoes[chave]?.cancel()
        gravacoes[chave] = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 400_000_000)
            guard !Task.isCancelled else { return }
            do {
                try await acao()
            } catch {
                guard let self else { return }
                self.erro = self.mensagem(error)
            }
            self?.gravacoes[chave] = nil
        }
    }

    private func enviar(_ lote: WriteBatch) {
        lote.commit { [weak self] falha in
            if let falha { self?.erro = self?.mensagem(falha) }
        }
    }

    /// Traduz o erro do Firestore para uma frase que ajuda a pessoa a saber o
    /// que fazer. Os números são os códigos do Firestore — são eles que não
    /// mudam de uma versão do SDK para outra.
    private func mensagem(_ falha: Error) -> String {
        switch (falha as NSError).code {
        case 7:  // permission-denied
            return String(localized: "Sem permissão para ver estes dados. Saia e entre de novo na sua conta.")
        case 14: // unavailable
            return String(localized: "Sem conexão agora. O que você fizer fica salvo no celular e sobe quando a internet voltar.")
        case 16: // unauthenticated
            return String(localized: "Sua sessão expirou. Entre de novo para continuar.")
        default:
            return String(localized: "Não deu para falar com o servidor agora. Tente de novo em instantes.")
        }
    }
}
