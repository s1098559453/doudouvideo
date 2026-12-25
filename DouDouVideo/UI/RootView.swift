import SwiftUI

/// 根视图：底部三栏（首页 / 频道 / 我的）
struct RootView: View {
    @StateObject private var store = VideoStore()
    @StateObject private var favorites = FavoritesStore()
    @StateObject private var history = HistoryStore()

    var body: some View {
        TabView {
            HomeView()
                .tabItem {
                    Image(systemName: "house.fill")
                    Text("首页")
                }

            ChannelView()
                .tabItem {
                    Image(systemName: "square.grid.2x2.fill")
                    Text("频道")
                }

            ProfileView()
                .tabItem {
                    Image(systemName: "person.fill")
                    Text("我的")
                }
        }
        .accentColor(DDVTheme.accent)
        .environmentObject(store)
        .environmentObject(favorites)
        .environmentObject(history)
    }
}
