import SwiftUI

/// 我的：个人信息、收藏、观看历史、设置入口
struct ProfileView: View {
    @EnvironmentObject private var favorites: FavoritesStore
    @EnvironmentObject private var history: HistoryStore
    @EnvironmentObject private var router: AppRouter

    var body: some View {
        NavigationView {
            ZStack {
                DDVTheme.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        profileHeader
                        statsRow

                        if !history.items.isEmpty {
                            historySection
                        }
                        if !favorites.videos.isEmpty {
                            favoritesSection
                        }

                        settingsLink
                    }
                    .padding(.top, 12)
                    .padding(.bottom, 96)
                }
            }
            .navigationBarHidden(true)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    // MARK: - 头部

    private var profileHeader: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(DDVTheme.cardGradient)
                    .frame(width: 64, height: 64)
                Text("豆")
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("豆豆视频")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(DDVTheme.textPrimary)
                Text("作者：曹逗逗")
                    .font(.system(size: 12))
                    .foregroundColor(DDVTheme.textSecondary)
                Text("免会员 · 无广告 · 超清流畅")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(DDVTheme.accent)
            }

            Spacer()
        }
        .padding(16)
        .background(DDVTheme.surface)
        .cornerRadius(16)
        .padding(.horizontal, 16)
    }

    private var statsRow: some View {
        HStack(spacing: 12) {
            statCard(title: "我的收藏", value: "\(favorites.videos.count)")
            statCard(title: "观看历史", value: "\(history.items.count)")
        }
        .padding(.horizontal, 16)
    }

    private func statCard(title: String, value: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.system(size: 20, weight: .heavy))
                .foregroundColor(DDVTheme.textPrimary)
            Text(title)
                .font(.system(size: 11))
                .foregroundColor(DDVTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 70)
        .background(DDVTheme.surface)
        .cornerRadius(12)
    }

    // MARK: - 观看历史

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "观看历史", subtitle: "\(history.items.count) 部")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(history.items.prefix(12)) { item in
                        Button {
                            router.openDetail(item.video)
                        } label: {
                            PosterCard(video: item.video, width: 104)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    // MARK: - 我的收藏

    private var favoritesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "我的收藏", subtitle: "\(favorites.videos.count) 部")

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(favorites.videos.prefix(12)) { video in
                        Button {
                            router.openDetail(video)
                        } label: {
                            PosterCard(video: video, width: 104)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    // MARK: - 设置入口

    private var settingsLink: some View {
        NavigationLink(destination: SettingsView()) {
            HStack(spacing: 12) {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 16))
                    .foregroundColor(DDVTheme.accent)
                    .frame(width: 32, height: 32)
                    .background(DDVTheme.chipSelectedBackground)
                    .cornerRadius(8)
                Text("设置")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(DDVTheme.textPrimary)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(DDVTheme.textSecondary)
            }
            .padding(14)
            .background(DDVTheme.surface)
            .cornerRadius(12)
            .padding(.horizontal, 16)
        }
        .buttonStyle(PlainButtonStyle())
    }
}
