import SwiftUI

/// 首页：搜索、轮播、分类、热播榜、最新更新、为你推荐
struct HomeView: View {
    @EnvironmentObject private var store: VideoStore
    @EnvironmentObject private var router: AppRouter

    @State private var bannerIndex = 0
    private let bannerTimer = Timer.publish(every: 4, on: .main, in: .common).autoconnect()
    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    private var cardWidth: CGFloat {
        let width = UIScreen.main.bounds.width
        return max(90, (width - 32 - 20) / 3)
    }

    var body: some View {
        ZStack {
            DDVTheme.background.ignoresSafeArea()

            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    topBar

                    if store.isLoading && store.latest.isEmpty {
                        LoadingView(text: "正在加载精彩内容…")
                    } else if let message = store.errorMessage, store.latest.isEmpty {
                        ErrorView(message: message) {
                            Task { await store.loadHome(force: true) }
                        }
                    } else {
                        banner
                        categoryChips
                        hotSection
                        latestSection
                        recommendSection
                    }
                }
                .padding(.top, 8)
                .padding(.bottom, 96)
            }
            .refreshable {
                await store.loadHome(force: true)
            }
        }
        .onAppear {
            Task { await store.loadHome() }
        }
        .onReceive(bannerTimer) { _ in
            guard store.featured.count > 1 else { return }
            withAnimation(.easeInOut(duration: 0.35)) {
                bannerIndex = (bannerIndex + 1) % store.featured.count
            }
        }
    }

    // MARK: - 顶部

    private var topBar: some View {
        HStack(spacing: 10) {
            Text("豆豆视频")
                .font(.system(size: 22, weight: .heavy))
                .foregroundColor(.white)

            Button {
                router.openSearch()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(DDVTheme.textSecondary)
                    Text("搜索电影、电视剧、综艺")
                        .foregroundColor(DDVTheme.textSecondary)
                    Spacer()
                }
                .font(.system(size: 13))
                .padding(.horizontal, 12)
                .frame(height: 36)
                .background(DDVTheme.surface)
                .cornerRadius(18)
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(.horizontal, 16)
    }

    // MARK: - 轮播

    @ViewBuilder
    private var banner: some View {
        if !store.featured.isEmpty {
            TabView(selection: $bannerIndex) {
                ForEach(store.featured.indices, id: \.self) { index in
                    Button {
                        router.openDetail(store.featured[index])
                    } label: {
                        bannerCard(store.featured[index])
                    }
                    .buttonStyle(PlainButtonStyle())
                    .tag(index)
                }
            }
            .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
            .frame(height: 186)
            .padding(.horizontal, 16)
            .overlay(
                HStack(spacing: 5) {
                    ForEach(store.featured.indices, id: \.self) { index in
                        Capsule()
                            .fill(index == bannerIndex ? DDVTheme.accent : Color.white.opacity(0.4))
                            .frame(width: index == bannerIndex ? 14 : 5, height: 5)
                    }
                }
                .padding(.bottom, 10),
                alignment: .bottom
            )
        }
    }

    private func bannerCard(_ item: VideoItem) -> some View {
        ZStack {
            // 模糊背景：避免竖版海报硬拉伸成横幅
            PosterImage(urlString: item.pic)
                .frame(maxWidth: .infinity)
                .frame(height: 186)
                .blur(radius: 26)
                .scaleEffect(1.25)
                .opacity(0.75)

            Color.black.opacity(0.35)

            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        Text("免费")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(DDVTheme.accent)
                            .clipShape(Capsule())
                        if !item.remarks.isEmpty {
                            Text(item.remarks)
                                .font(.system(size: 11))
                                .foregroundColor(.white.opacity(0.8))
                                .lineLimit(1)
                        }
                    }

                    Text(item.name)
                        .font(.system(size: 20, weight: .heavy))
                        .foregroundColor(.white)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    if !item.metaText.isEmpty {
                        Text(item.metaText)
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.75))
                            .lineLimit(1)
                    }

                    HStack(spacing: 5) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 10))
                        Text("立即观看")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(DDVTheme.cardGradient)
                    .clipShape(Capsule())
                    .padding(.top, 2)
                }

                Spacer(minLength: 8)

                // 清晰海报：保持原始竖版比例
                PosterImage(urlString: item.pic)
                    .frame(width: 96, height: 132)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .shadow(color: Color.black.opacity(0.45), radius: 10, x: 0, y: 6)
            }
            .padding(.horizontal, 16)
        }
        .frame(height: 186)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    // MARK: - 分类快捷入口

    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(VideoCategories.homeChips.indices, id: \.self) { index in
                    let chip = VideoCategories.homeChips[index]
                    Button {
                        router.channelGroup = chip.groupIndex
                        withAnimation(.easeInOut(duration: 0.2)) {
                            router.tab = 1
                        }
                    } label: {
                        Text(chip.title)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.white)
                            .padding(.horizontal, 14)
                            .frame(height: 32)
                            .background(DDVTheme.surface)
                            .cornerRadius(16)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.horizontal, 16)
        }
    }

    // MARK: - 热播榜

    @ViewBuilder
    private var hotSection: some View {
        if !store.hot.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "热播榜", subtitle: "大家都在看")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(store.hot.prefix(10).indices, id: \.self) { index in
                            Button {
                                router.openDetail(store.hot[index])
                            } label: {
                                PosterCard(video: store.hot[index], width: 104, rank: index + 1)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
        }
    }

    // MARK: - 最新更新

    @ViewBuilder
    private var latestSection: some View {
        if !store.latest.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "最新更新", subtitle: "每日更新")
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(store.latest.prefix(12)) { item in
                        Button {
                            router.openDetail(item)
                        } label: {
                            PosterCard(video: item, width: cardWidth)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    // MARK: - 为你推荐

    @ViewBuilder
    private var recommendSection: some View {
        if !store.recommended.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "为你推荐", subtitle: "猜你喜欢")
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(store.recommended.prefix(12)) { item in
                        Button {
                            router.openDetail(item)
                        } label: {
                            PosterCard(video: item, width: cardWidth)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }
}
