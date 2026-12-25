import SwiftUI

/// 播放请求
struct PlaybackRequest: Identifiable {
    let id = UUID()
    let video: VideoItem
    let groupIndex: Int
    let episodeIndex: Int
}

/// 影视详情页：海报、评分、简介、选集、猜你喜欢
struct DetailView: View {
    let video: VideoItem

    @EnvironmentObject private var favorites: FavoritesStore
    @EnvironmentObject private var history: HistoryStore
    @Environment(\.dismiss) private var dismiss

    @State private var detail: VideoItem?
    @State private var groupIndex = 0
    @State private var showFullDesc = false
    @State private var related: [VideoItem] = []
    @State private var cover: DetailCover?

    private enum DetailCover: Identifiable {
        case player(PlaybackRequest)
        case related(VideoItem)

        var id: String {
            switch self {
            case .player(let request): return "player-\(request.id.uuidString)"
            case .related(let video): return "related-\(video.id)"
            }
        }
    }

    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    private var cardWidth: CGFloat {
        let width = UIScreen.main.bounds.width
        return max(90, (width - 32 - 20) / 3)
    }

    private var current: VideoItem {
        detail ?? video
    }

    private var is4K: Bool {
        current.name.localizedCaseInsensitiveContains("4k")
            || current.remarks.localizedCaseInsensitiveContains("4k")
            || episodes.contains { $0.name.localizedCaseInsensitiveContains("4k") }
    }

    private var groups: [PlayGroup] {
        current.playGroups
    }

    private var episodes: [Episode] {
        guard !groups.isEmpty else { return [] }
        return groups[min(groupIndex, groups.count - 1)].episodes
    }

    var body: some View {
        ZStack {
            DDVTheme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                topBar

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        header
                        actionRow

                        if !current.content.isEmpty {
                            descSection
                        }

                        episodesSection

                        if !related.isEmpty {
                            relatedSection
                        }
                    }
                    .padding(.bottom, 30)
                }
            }
        }
        .navigationBarHidden(true)
        .simultaneousGesture(
            DragGesture(minimumDistance: 30)
                .onEnded { value in
                    if value.translation.width > 90 && abs(value.translation.height) < 70 {
                        dismiss()
                    }
                }
        )
        .onAppear {
            Task { await load() }
        }
        .fullScreenCover(item: $cover) { item in
            switch item {
            case .player(let request):
                PlayerView(
                    video: request.video,
                    groupIndex: request.groupIndex,
                    episodeIndex: request.episodeIndex
                )
                .environmentObject(history)
            case .related(let video):
                DetailView(video: video)
                    .environmentObject(favorites)
                    .environmentObject(history)
            }
        }
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 34, height: 34)
                    .background(DDVTheme.surface)
                    .clipShape(Circle())
            }
            .buttonStyle(PlainButtonStyle())

            Spacer()

            Text(current.name)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(.white)
                .lineLimit(1)

            Spacer()

            Color.clear
                .frame(width: 34, height: 34)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    // MARK: - 头部

    private var header: some View {
        ZStack(alignment: .bottom) {
            PosterImage(urlString: current.pic)
                .frame(maxWidth: .infinity)
                .frame(height: 230)
                .blur(radius: 16)
                .opacity(0.45)

            LinearGradient(
                colors: [Color.clear, DDVTheme.background],
                startPoint: .top,
                endPoint: .bottom
            )

            HStack(alignment: .bottom, spacing: 12) {
                PosterImage(urlString: current.pic)
                    .frame(width: 104, height: 144)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .shadow(color: Color.black.opacity(0.4), radius: 8, x: 0, y: 4)

                VStack(alignment: .leading, spacing: 6) {
                    Text(current.name)
                        .font(.system(size: 19, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(2)

                    if !current.displayScore.isEmpty {
                        HStack(spacing: 4) {
                            Image(systemName: "star.fill")
                                .font(.system(size: 11))
                                .foregroundColor(DDVTheme.accent)
                            Text("\(current.displayScore) 分")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(DDVTheme.accent)
                        }
                    }

                    if !current.metaText.isEmpty {
                        Text(current.metaText)
                            .font(.system(size: 12))
                            .foregroundColor(DDVTheme.textSecondary)
                            .lineLimit(1)
                    }

                    if !current.remarks.isEmpty {
                        Text(current.remarks)
                            .font(.system(size: 12))
                            .foregroundColor(DDVTheme.textSecondary)
                            .lineLimit(1)
                    }

                    Text(is4K ? "4K超清 · 免费观看 · 无需会员" : "免费观看 · 无需会员")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(DDVTheme.accent)
                }

                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        }
        .frame(height: 230)
    }

    // MARK: - 按钮

    private var actionRow: some View {
        HStack(spacing: 12) {
            Button {
                startPlayback()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "play.fill")
                    Text("免费播放")
                }
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 44)
                .background(DDVTheme.cardGradient)
                .cornerRadius(22)
            }
            .buttonStyle(PlainButtonStyle())
            .disabled(groups.isEmpty)
            .opacity(groups.isEmpty ? 0.5 : 1)

            Button {
                favorites.toggle(current)
            } label: {
                VStack(spacing: 2) {
                    Image(systemName: favorites.isFavorite(current) ? "star.fill" : "star")
                        .font(.system(size: 17))
                        .foregroundColor(favorites.isFavorite(current) ? DDVTheme.accent : .white)
                    Text(favorites.isFavorite(current) ? "已收藏" : "收藏")
                        .font(.system(size: 10))
                        .foregroundColor(DDVTheme.textSecondary)
                }
                .frame(width: 56, height: 44)
                .background(DDVTheme.surface)
                .cornerRadius(12)
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(.horizontal, 16)
    }

    // MARK: - 简介

    private var descSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("简介")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)

            Text(current.content)
                .font(.system(size: 13))
                .foregroundColor(DDVTheme.textSecondary)
                .lineLimit(showFullDesc ? nil : 3)
                .lineSpacing(3)

            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showFullDesc.toggle()
                }
            } label: {
                Text(showFullDesc ? "收起" : "展开全部")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(DDVTheme.accent)
            }
            .buttonStyle(PlainButtonStyle())

            if !current.actor.isEmpty {
                Text("主演：\(current.actor)")
                    .font(.system(size: 12))
                    .foregroundColor(DDVTheme.textSecondary)
                    .lineLimit(2)
            }
            if !current.director.isEmpty {
                Text("导演：\(current.director)")
                    .font(.system(size: 12))
                    .foregroundColor(DDVTheme.textSecondary)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 16)
    }

    // MARK: - 选集

    @ViewBuilder
    private var episodesSection: some View {
        if !groups.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text("选集")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)

                if groups.count > 1 {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(groups.indices, id: \.self) { index in
                                Button {
                                    groupIndex = index
                                } label: {
                                    Text(groups[index].name)
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(index == groupIndex ? .white : DDVTheme.textSecondary)
                                        .padding(.horizontal, 12)
                                        .frame(height: 30)
                                        .background(index == groupIndex ? DDVTheme.accent : DDVTheme.surface)
                                        .cornerRadius(15)
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                }

                let currentEpisodes = episodes
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 68), spacing: 8)], spacing: 8) {
                    ForEach(currentEpisodes.indices, id: \.self) { index in
                        Button {
                            cover = .player(PlaybackRequest(
                                video: current,
                                groupIndex: min(groupIndex, groups.count - 1),
                                episodeIndex: index
                            ))
                        } label: {
                            Text(currentEpisodes[index].name)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.white)
                                .lineLimit(1)
                                .frame(maxWidth: .infinity)
                                .frame(height: 34)
                                .background(DDVTheme.surface)
                                .cornerRadius(8)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                .padding(.horizontal, 16)
            }
        }
    }

    // MARK: - 猜你喜欢

    private var relatedSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "猜你喜欢")

            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(related) { item in
                    Button {
                        cover = .related(item)
                    } label: {
                        PosterCard(video: item, width: cardWidth)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.horizontal, 16)
        }
    }

    // MARK: - 数据

    @MainActor
    private func load() async {
        let base = video.sourceBase ?? VideoAPI.baseURL
        if let full = try? await VideoAPI.detail(id: video.id, base: base) {
            var copy = full
            copy.sourceBase = base
            detail = copy
            if let historyItem = history.item(for: copy), !copy.playGroups.isEmpty {
                groupIndex = min(historyItem.groupIndex, copy.playGroups.count - 1)
            }
        }

        if related.isEmpty {
            let result = try? await VideoAPI.list(type: VideoAPI.movieType, page: 1)
            if let items = result?.items {
                related = Array(items.filter { $0.id != video.id }.prefix(6))
            }
        }
    }

    private func startPlayback() {
        guard !groups.isEmpty else { return }
        let safeGroup = min(groupIndex, groups.count - 1)
        let eps = groups[safeGroup].episodes
        guard !eps.isEmpty else { return }

        var index = 0
        if let historyItem = history.item(for: current), historyItem.groupIndex == safeGroup {
            index = min(historyItem.episodeIndex, eps.count - 1)
        }

        // 有 4K 片源时优先用 4K
        if !eps[index].name.localizedCaseInsensitiveContains("4k"),
           let fourK = eps.firstIndex(where: { $0.name.localizedCaseInsensitiveContains("4k") }) {
            index = fourK
        }

        cover = .player(PlaybackRequest(video: current, groupIndex: safeGroup, episodeIndex: index))
    }
}
