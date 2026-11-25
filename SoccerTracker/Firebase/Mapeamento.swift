import FirebaseFirestore
import Foundation

// Conversão entre os objetos do app e os documentos do Firestore.
//
// Fica tudo num arquivo só, de propósito: quem for mexer no formato do banco
// olha um lugar e vê, lado a lado, como cada coisa é gravada e como é lida.
// Os nomes dos campos são iguais aos das propriedades, para não precisar
// decorar duas versões de cada nome.
//
// `aplicar` só escreve quando o valor realmente mudou. Assim um snapshot que
// repete o que já está na tela não faz o SwiftUI redesenhar à toa.

// MARK: - Racha

extension Racha {
    var camposFirestore: [String: Any] {
        [
            "name": name,
            "date": Timestamp(date: date),
            "venue": venue,
            "goalLimit": goalLimit,
            "lengthMinutes": lengthMinutes,
            "ownerID": ownerID ?? ""
        ]
    }

    func aplicar(_ campos: [String: Any]) {
        if let valor = campos["name"] as? String, valor != name { name = valor }
        if let valor = (campos["date"] as? Timestamp)?.dateValue(), valor != date { date = valor }
        if let valor = campos["venue"] as? String, valor != venue { venue = valor }
        if let valor = campos["goalLimit"] as? Int, valor != goalLimit { goalLimit = valor }
        if let valor = campos["lengthMinutes"] as? Int, valor != lengthMinutes { lengthMinutes = valor }
        if let valor = campos["ownerID"] as? String, !valor.isEmpty, valor != ownerID { ownerID = valor }
    }
}

// MARK: - Time (com os jogadores dentro)

extension Team {
    var camposFirestore: [String: Any] {
        [
            "name": name,
            "colorIndex": colorIndex,
            "createdAt": Timestamp(date: createdAt),
            "players": players.map { ["id": $0.id.uuidString, "name": $0.name] }
        ]
    }

    func aplicar(_ campos: [String: Any]) {
        if let valor = campos["name"] as? String, valor != name { name = valor }
        if let valor = campos["colorIndex"] as? Int, valor != colorIndex { colorIndex = valor }
        if let valor = (campos["createdAt"] as? Timestamp)?.dateValue(), valor != createdAt { createdAt = valor }

        // Os jogadores que já existem são reaproveitados, e não trocados por
        // objetos novos: é o que mantém a foto já carregada e não faz a lista
        // piscar na tela a cada resposta do servidor.
        let lista = campos["players"] as? [[String: Any]] ?? []
        var atualizados: [Player] = []
        for item in lista {
            guard
                let texto = item["id"] as? String,
                let identificador = UUID(uuidString: texto)
            else { continue }
            let nome = item["name"] as? String ?? ""
            let jogador = players.first { $0.id == identificador } ?? Player(id: identificador, name: nome)
            if jogador.name != nome { jogador.name = nome }
            jogador.team = self
            atualizados.append(jogador)
        }
        if atualizados.map(\.id) != players.map(\.id) || atualizados.count != players.count {
            players = atualizados
        }
    }
}

// MARK: - Partida (com os gols dentro)

extension Match {
    var camposFirestore: [String: Any] {
        var campos: [String: Any] = [
            "date": Timestamp(date: date),
            "status": statusRaw,
            "goalLimit": goalLimit,
            "lengthMinutes": lengthMinutes,
            "goals": goals.map(\.camposFirestore)
        ]
        // Campos opcionais: quando não têm valor, simplesmente não vão para o
        // documento (em vez de ir como nulo).
        if let homeTeamID { campos["homeTeamID"] = homeTeamID.uuidString }
        if let awayTeamID { campos["awayTeamID"] = awayTeamID.uuidString }
        if let timerEndsAt { campos["timerEndsAt"] = Timestamp(date: timerEndsAt) }
        if let timerRemaining { campos["timerRemaining"] = timerRemaining }
        return campos
    }

    func aplicar(_ campos: [String: Any]) {
        if let valor = (campos["date"] as? Timestamp)?.dateValue(), valor != date { date = valor }
        if let valor = campos["status"] as? String, valor != statusRaw { statusRaw = valor }
        if let valor = campos["goalLimit"] as? Int, valor != goalLimit { goalLimit = valor }
        if let valor = campos["lengthMinutes"] as? Int, valor != lengthMinutes { lengthMinutes = valor }

        let casa = (campos["homeTeamID"] as? String).flatMap(UUID.init(uuidString:))
        if casa != homeTeamID { homeTeamID = casa }
        let fora = (campos["awayTeamID"] as? String).flatMap(UUID.init(uuidString:))
        if fora != awayTeamID { awayTeamID = fora }

        let fim = (campos["timerEndsAt"] as? Timestamp)?.dateValue()
        if fim != timerEndsAt { timerEndsAt = fim }
        let resto = campos["timerRemaining"] as? Double
        if resto != timerRemaining { timerRemaining = resto }

        let lista = campos["goals"] as? [[String: Any]] ?? []
        var atualizados: [Goal] = []
        for item in lista {
            guard
                let texto = item["id"] as? String,
                let identificador = UUID(uuidString: texto)
            else { continue }
            let gol = goals.first { $0.id == identificador } ?? Goal(id: identificador, scorerID: nil)
            gol.aplicar(item)
            gol.match = self
            atualizados.append(gol)
        }
        if atualizados.map(\.id) != goals.map(\.id) {
            goals = atualizados
        }
    }
}

// MARK: - Gol

extension Goal {
    var camposFirestore: [String: Any] {
        var campos: [String: Any] = [
            "id": id.uuidString,
            "minute": minute,
            "isOwnGoal": isOwnGoal,
            "createdAt": Timestamp(date: createdAt)
        ]
        if let scorerID { campos["scorerID"] = scorerID.uuidString }
        if let assisterID { campos["assisterID"] = assisterID.uuidString }
        return campos
    }

    func aplicar(_ campos: [String: Any]) {
        if let valor = campos["minute"] as? Int, valor != minute { minute = valor }
        if let valor = campos["isOwnGoal"] as? Bool, valor != isOwnGoal { isOwnGoal = valor }
        if let valor = (campos["createdAt"] as? Timestamp)?.dateValue(), valor != createdAt { createdAt = valor }

        let autor = (campos["scorerID"] as? String).flatMap(UUID.init(uuidString:))
        if autor != scorerID { scorerID = autor }
        let assistente = (campos["assisterID"] as? String).flatMap(UUID.init(uuidString:))
        if assistente != assisterID { assisterID = assistente }
    }
}
