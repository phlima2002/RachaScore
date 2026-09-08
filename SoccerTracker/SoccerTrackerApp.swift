import SwiftUI
import SwiftData

@main
struct SoccerTrackerApp: App {
    private let container: ModelContainer
    @State private var session = AuthSession()

    init() {
        let schema = Schema([
            Account.self,
            Racha.self,
            Team.self,
            Player.self,
            Match.self,
            Goal.self
        ])
        let configuration = ModelConfiguration(schema: schema)

        do {
            container = try ModelContainer(for: schema, configurations: configuration)
        } catch {
            #if DEBUG
            // The store on disk predates a model change and can't be migrated.
            // During development that's expected — start from a clean store
            // rather than crashing on launch. Never do this in a shipped build.
            SoccerTrackerApp.deleteStore(at: configuration.url)
            do {
                container = try ModelContainer(for: schema, configurations: configuration)
            } catch {
                fatalError("Could not create the data store even after resetting it: \(error)")
            }
            #else
            fatalError("Could not open the data store: \(error)")
            #endif
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(session)
                .environment(\.locale, .app)
        }
        .modelContainer(container)
    }

    private static func deleteStore(at url: URL) {
        let manager = FileManager.default
        for path in [url.path, url.path + "-shm", url.path + "-wal"] {
            try? manager.removeItem(atPath: path)
        }
    }
}
