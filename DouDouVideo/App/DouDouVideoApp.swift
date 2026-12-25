import SwiftUI

@main
struct DouDouVideoApp: App {
    @StateObject private var sourceManager = SourceManager()
    @StateObject private var favorites = FavoritesStore()
    @StateObject private var history = HistoryStore()

    var body: some Scene {
        WindowGroup {
            HomeView()
                .environmentObject(sourceManager)
                .environmentObject(favorites)
                .environmentObject(history)
                .preferredColorScheme(.dark)
        }
    }
}
