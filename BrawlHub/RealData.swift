import Foundation

// Modèles renvoyés par le serveur BrawlHub (server.py)

struct ListResponse<T: Decodable>: Decodable {
    let list: [T]
}

struct ServerMode: Decodable, Identifiable {
    let id: Int
    let name: String
    let description: String?
    let imageUrl: String?
}

struct ServerMap: Decodable, Identifiable {
    let id: Int
    let name: String
    let imageUrl: String?
    let gameMode: String?
}

struct ServerUpdate: Decodable, Identifiable {
    let title: String
    let version: String
    let date: String
    let summary: String
    let details: [String]
    var id: String { version }
}

// Appels vers le serveur

enum RealDataAPI {
    static func fetch<T: Decodable>(_ path: String, type: T.Type) async throws -> T {
        guard let url = URL(string: AppConfig.serverURL + path) else {
            throw ServerError.notConfigured
        }
        var req = URLRequest(url: url)
        req.timeoutInterval = 20
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: req)
        } catch {
            throw ServerError.unreachable
        }
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw ServerError.unreachable
        }
        return try JSONDecoder().decode(T.self, from: data)
    }
}

// États observés par les vues

@MainActor
final class ModesStore: ObservableObject {
    @Published var modes: [ServerMode] = []
    @Published var maps: [ServerMap] = []
    @Published var loading = false
    @Published var error: String?

    // Cartes regroupées par nom de mode
    func maps(for mode: ServerMode) -> [ServerMap] {
        maps.filter { $0.gameMode == mode.name }
    }

    func load() async {
        loading = true
        error = nil
        do {
            modes = try await RealDataAPI.fetch("/modes", type: ListResponse<ServerMode>.self).list
            maps = try await RealDataAPI.fetch("/maps", type: ListResponse<ServerMap>.self).list
        } catch {
            self.error = "Impossible de charger les modes. Le serveur est-il allumé ?"
        }
        loading = false
    }
}

@MainActor
final class UpdatesStore: ObservableObject {
    @Published var updates: [ServerUpdate] = []
    @Published var loading = false
    @Published var error: String?

    func load() async {
        loading = true
        error = nil
        do {
            updates = try await RealDataAPI.fetch("/updates", type: ListResponse<ServerUpdate>.self).list
        } catch {
            self.error = "Impossible de charger les mises à jour. Le serveur est-il allumé ?"
        }
        loading = false
    }
}
