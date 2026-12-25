import SwiftUI

/// 根视图：可左右滑动切换的底部三栏（首页 / 排行榜 / 我的）+ 自定义底部导航栏
struct RootView: View {
    @StateObject private var store = VideoStore()
    @StateObject private var favorites = FavoritesStore()
    @StateObject private var history = HistoryStore()
    @StateObject private var router = AppRouter()

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $router.tab) {
                HomeView()
                    .tag(0)

                RankingView()
                    .tag(1)

                ProfileView()
                    .tag(2)
            }
            .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
            .ignoresSafeArea(edges: .bottom)

            tabBar
        }
        .background(DDVTheme.background.ignoresSafeArea())
        .environmentObject(store)
        .environmentObject(favorites)
        .environmentObject(history)
        .environmentObject(router)
        .fullScreenCover(item: $router.cover) { cover in
            switch cover {
            case .detail(let video):
                DetailView(video: video)
                    .environmentObject(favorites)
                    .environmentObject(history)
            case .search:
                SearchView()
                    .environmentObject(favorites)
                    .environmentObject(history)
            }
        }
    }

    private var tabBar: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(Color.black.opacity(0.06))
                .frame(height: 0.5)
            HStack(spacing: 0) {
                tabButton(index: 0, icon: "house.fill", title: "首页")
                tabButton(index: 1, icon: "chart.bar.fill", title: "排行榜")
                tabButton(index: 2, icon: "person.fill", title: "我的")
            }
            .padding(.top, 8)
            .padding(.bottom, 6)
        }
        .background(
            DDVTheme.background
                .ignoresSafeArea(edges: .bottom)
        )
    }

    private func tabButton(index: Int, icon: String, title: String) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.2)) {
                router.tab = index
            }
        } label: {
            VStack(spacing: 3) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                Text(title)
                    .font(.system(size: 10, weight: .medium))
            }
            .foregroundColor(router.tab == index ? DDVTheme.accent : DDVTheme.textSecondary)
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PlainButtonStyle())
    }
}
