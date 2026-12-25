import SwiftUI

/// 首页：标题、搜索、最近播放、收藏、直播源网格
struct HomeView: View {
    @EnvironmentObject private var sourceManager: SourceManager
    @EnvironmentObject private var favorites: FavoritesStore
    @EnvironmentObject private var history: HistoryStore

    @State private var showAddSource = false
    @State private var showSearch = false
    @State private var showSettings = false
    @State private var playingChannel: Channel?

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    var body: some View {
        NavigationView {
            ZStack {
                DDVTheme.background.ignoresSafeArea()

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 20) {
                        header
                        searchBar

                        if !history.channels.isEmpty {
                            channelRail("最近播放", channels: Array(history.channels.prefix(12)))
                        }
                        if !favorites.channels.isEmpty {
                            channelRail("我的收藏", channels: favorites.channels)
                        }

                        sourceSection
                        footer
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    .padding(.bottom, 30)
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showAddSource) {
                AddSourceView()
                    .environmentObject(sourceManager)
            }
            .sheet(isPresented: $showSearch) {
                SearchView()
                    .environmentObject(sourceManager)
                    .environmentObject(favorites)
                    .environmentObject(history)
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
                    .environmentObject(sourceManager)
                    .environmentObject(favorites)
                    .environmentObject(history)
            }
            .fullScreenCover(item: $playingChannel) { channel in
                PlayerView(channel: channel)
                    .environmentObject(favorites)
                    .environmentObject(history)
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    // MARK: - 顶部

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(DDVTheme.cardGradient)
                    .frame(width: 46, height: 46)
                Image(systemName: "play.tv.fill")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("豆豆视频")
                    .font(.system(size: 26, weight: .heavy))
                    .foregroundColor(.white)
                Text("随心乐享，每一天")
                    .font(.system(size: 12))
                    .foregroundColor(DDVTheme.textSecondary)
            }

            Spacer()

            Button { showSearch = true } label: { iconButton("magnifyingglass") }
                .buttonStyle(PlainButtonStyle())
            Button { showAddSource = true } label: { iconButton("plus") }
                .buttonStyle(PlainButtonStyle())
            Button { showSettings = true } label: { iconButton("gearshape.fill") }
                .buttonStyle(PlainButtonStyle())
        }
    }

    private func iconButton(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 15, weight: .semibold))
            .foregroundColor(.white)
            .frame(width: 36, height: 36)
            .background(DDVTheme.surface)
            .clipShape(Circle())
    }

    private var searchBar: some View {
        Button {
            showSearch = true
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(DDVTheme.textSecondary)
                Text("搜索频道、分类")
                    .foregroundColor(DDVTheme.textSecondary)
                Spacer()
            }
            .font(.system(size: 14))
            .padding(.horizontal, 14)
            .frame(height: 42)
            .background(DDVTheme.surface)
            .cornerRadius(12)
        }
        .buttonStyle(PlainButtonStyle())
    }

    // MARK: - 频道横排

    private func channelRail(_ title: String, channels: [Channel]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(title, trailing: "\(channels.count)")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(channels) { channel in
                        Button {
                            playingChannel = channel
                        } label: {
                            channelCard(channel)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
            }
        }
    }

    private func channelCard(_ channel: Channel) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(DDVTheme.surfaceLight)
                    .frame(width: 128, height: 72)
                channelLogo(channel, size: 44)
            }
            Text(channel.name)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white)
                .lineLimit(1)
                .frame(width: 128, alignment: .leading)
        }
    }

    private func channelLogo(_ channel: Channel, size: CGFloat) -> some View {
        Group {
            if !channel.logo.isEmpty, let url = URL(string: channel.logo) {
                AsyncImage(url: url) { image in
                    image.resizable().scaledToFit()
                } placeholder: {
                    Image(systemName: "tv")
                        .foregroundColor(DDVTheme.textSecondary)
                }
                .frame(width: size, height: size)
            } else {
                Image(systemName: "tv")
                    .font(.system(size: size * 0.5))
                    .foregroundColor(DDVTheme.textSecondary)
            }
        }
    }

    // MARK: - 直播源

    private var sourceSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("直播源", trailing: "\(sourceManager.sources.count) 个")

            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(sourceManager.sources) { source in
                    NavigationLink(destination: ChannelListView(source: source)) {
                        sourceCard(source, index: sourceManager.sources.firstIndex(where: { $0.id == source.id }) ?? 0)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .contextMenu {
                        Button {
                            Task { await sourceManager.loadChannels(for: source, force: true) }
                        } label: {
                            Label("刷新频道", systemImage: "arrow.clockwise")
                        }
                        Button {
                            UIPasteboard.general.string = source.url
                        } label: {
                            Label("复制源地址", systemImage: "doc.on.doc")
                        }
                        if !source.isBuiltin {
                            Button(role: .destructive) {
                                sourceManager.removeSource(source)
                            } label: {
                                Label("删除源", systemImage: "trash")
                            }
                        }
                    }
                }
            }
        }
    }

    private func sourceCard(_ source: Source, index: Int) -> some View {
        let palettes: [[Color]] = [
            [Color(red: 1.0, green: 0.45, blue: 0.25), Color(red: 0.95, green: 0.22, blue: 0.45)],
            [Color(red: 0.25, green: 0.55, blue: 1.0), Color(red: 0.35, green: 0.25, blue: 0.95)],
            [Color(red: 0.15, green: 0.75, blue: 0.65), Color(red: 0.10, green: 0.45, blue: 0.75)],
            [Color(red: 0.95, green: 0.65, blue: 0.15), Color(red: 0.90, green: 0.30, blue: 0.20)],
            [Color(red: 0.55, green: 0.35, blue: 0.95), Color(red: 0.95, green: 0.35, blue: 0.65)]
        ]
        let colors = palettes[index % palettes.count]
        let loadedCount = sourceManager.channels(for: source).count
        let isLoading = sourceManager.loadingSourceIDs.contains(source.id)

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Image(systemName: "tv.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 34, height: 34)
                    .background(Color.white.opacity(0.18))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                Spacer()
                if source.isBuiltin {
                    Text("内置")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Color.white.opacity(0.22))
                        .clipShape(Capsule())
                }
            }

            Spacer(minLength: 8)

            Text(source.name)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)
                .lineLimit(1)

            HStack(spacing: 4) {
                if isLoading {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .scaleEffect(0.55)
                        .frame(width: 10, height: 10)
                }
                Text(isLoading ? "加载中…" : (loadedCount > 0 ? "\(loadedCount) 个频道" : source.category))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.white.opacity(0.85))
                    .lineLimit(1)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 118, alignment: .leading)
        .background(
            LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .cornerRadius(16)
        .shadow(color: colors[0].opacity(0.35), radius: 8, x: 0, y: 4)
    }

    // MARK: - 其他

    private func sectionTitle(_ title: String, trailing: String?) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(.white)
            Spacer()
            if let trailing = trailing {
                Text(trailing)
                    .font(.system(size: 12))
                    .foregroundColor(DDVTheme.textSecondary)
            }
        }
    }

    private var footer: some View {
        VStack(spacing: 4) {
            Text("内置源来自公开网络，如失效请刷新或添加自定义源")
                .font(.system(size: 11))
                .foregroundColor(DDVTheme.textSecondary)
            Text("豆豆视频 · 作者 曹逗逗")
                .font(.system(size: 11))
                .foregroundColor(DDVTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 6)
    }
}
