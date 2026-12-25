import SwiftUI
import UIKit
import AVKit

/// 播放请求
struct PlaybackRequest: Identifiable {
    let id = UUID()
    let video: VideoItem
    let groupIndex: Int
    let episodeIndex: Int
    var startTime: Double = 0
}

/// 分享面板
struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

/// 发弹幕面板
struct DanmakuInputSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    let onSend: (String) -> Void

    var body: some View {
        ZStack {
            DDVTheme.background.ignoresSafeArea()
            VStack(spacing: 16) {
                Text("发弹幕")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(DDVTheme.textPrimary)
                    .padding(.top, 16)

                TextField("说点什么…", text: $text)
                    .textFieldStyle(.roundedBorder)
                    .padding(.horizontal, 16)

                Button {
                    let content = text.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !content.isEmpty {
                        onSend(content)
                    }
                    dismiss()
                } label: {
                    Text("发送")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 30)
                        .padding(.vertical, 10)
                        .background(DDVTheme.accent)
                        .cornerRadius(18)
                }
                .buttonStyle(PlainButtonStyle())

                Spacer()
            }
        }
    }
}

/// 内嵌播放器（详情页顶部，参考猫猫影视）
struct InlinePlayerView: View {
    @ObservedObject var model: PlayerModel
    let danmaku: [DanmakuComment]
    let onBack: () -> Void
    let onFullscreen: () -> Void

    @StateObject private var holder = PlayerControllerHolder()
    @State private var controlsVisible = true
    @State private var isDragging = false
    @State private var sliderValue: Double = 0
    @State private var dragStartTime: Double?
    @State private var seekPreview: Double?

    var body: some View {
        ZStack {
            Color.black
            PlayerSurface(player: model.player, holder: holder)
            DanmakuOverlay(comments: danmaku, currentTime: model.currentTime, isPlaying: model.isPlaying)
            overlay
        }
        .onReceive(model.$currentTime) { time in
            if !isDragging {
                sliderValue = time
            }
        }
        .onReceive(model.$duration) { duration in
            if !isDragging {
                sliderValue = min(sliderValue, max(duration, 0))
            }
        }
    }

    private var overlay: some View {
        ZStack {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        controlsVisible.toggle()
                    }
                }
                .gesture(dragSeekGesture)

            if let preview = seekPreview {
                VStack(spacing: 4) {
                    Image(systemName: preview >= (dragStartTime ?? 0) ? "forward.fill" : "backward.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                    Text("\(formatTime(preview)) / \(formatTime(model.duration))")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.white)
                        .monospacedDigit()
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(Color.black.opacity(0.6))
                .cornerRadius(12)
            }

            if model.failed {
                VStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 26))
                        .foregroundColor(.white)
                    Text("播放失败，请点“换源”")
                        .font(.system(size: 12))
                        .foregroundColor(.white)
                }
            } else if model.isBuffering {
                ProgressView()
                    .progressViewStyle(.circular)
            }

            VStack(spacing: 0) {
                HStack {
                    Button(action: onBack) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(width: 34, height: 34)
                            .background(Color.black.opacity(0.35))
                            .clipShape(Circle())
                    }
                    .buttonStyle(PlainButtonStyle())

                    Spacer()

                    Image(systemName: "tv")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 34, height: 34)
                        .background(Color.black.opacity(0.35))
                        .clipShape(Circle())
                }
                .padding(.horizontal, 10)
                .padding(.top, 8)

                Spacer()

                if controlsVisible {
                    HStack(spacing: 8) {
                        Button {
                            model.togglePlay()
                        } label: {
                            Image(systemName: model.isPlaying ? "pause.fill" : "play.fill")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(.white)
                                .frame(width: 28, height: 28)
                        }
                        .buttonStyle(PlainButtonStyle())

                        Text(formatTime(sliderValue))
                            .font(.system(size: 11))
                            .foregroundColor(.white)
                            .monospacedDigit()

                        Slider(
                            value: $sliderValue,
                            in: 0...max(model.duration, 1),
                            onEditingChanged: { editing in
                                isDragging = editing
                                if !editing {
                                    model.seek(to: sliderValue)
                                }
                            }
                        )
                        .accentColor(.white)

                        Text(formatTime(model.duration))
                            .font(.system(size: 11))
                            .foregroundColor(.white)
                            .monospacedDigit()

                        Button(action: onFullscreen) {
                            Image(systemName: "arrow.up.left.and.arrow.down.right")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(width: 36, height: 36)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                    .padding(.horizontal, 8)
                    .padding(.bottom, 4)
                }
            }
        }
    }

    private var dragSeekGesture: some Gesture {
        DragGesture(minimumDistance: 14)
            .onChanged { value in
                guard !model.failed, model.duration > 0 else { return }
                if dragStartTime == nil {
                    dragStartTime = model.currentTime
                }
                let width = max(UIScreen.main.bounds.width, 1)
                let delta = Double(value.translation.width / width) * 120
                let target = min(max((dragStartTime ?? 0) + delta, 0), model.duration)
                sliderValue = target
                seekPreview = target
                isDragging = true
            }
            .onEnded { _ in
                guard isDragging else { return }
                if let target = seekPreview {
                    model.seek(to: target)
                }
                isDragging = false
                dragStartTime = nil
                seekPreview = nil
            }
    }

    private func formatTime(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds > 0 else { return "00:00" }
        let total = Int(seconds)
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "%02d:%02d", minutes, secs)
    }
}

/// 影视详情页（参考猫猫影视）：顶部内嵌播放器 + 视频/讨论 + 换源/下载/收藏/分享 + 选集/画质 + 作品信息 + 演职人员
struct DetailView: View {
    let video: VideoItem

    @EnvironmentObject private var favorites: FavoritesStore
    @EnvironmentObject private var history: HistoryStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var inlineModel = PlayerModel()

    @State private var detail: VideoItem?
    @State private var groupIndex = 0
    @State private var episodeIndex = 0
    @State private var selectedTab = 0
    @State private var sheet: DetailSheet?
    @State private var showAlert = false
    @State private var alertText = ""
    @State private var showFullDesc = false
    @State private var related: [VideoItem] = []
    @State private var cover: DetailCover?
    @State private var started = false
    @State private var danmaku: [DanmakuComment] = []
    @State private var danmakuTask: Int = 0
    @State private var episodesSorted = false
    @State private var fullscreenActive = false

    private enum DetailSheet: String, Identifiable {
        case source
        case share
        case danmaku
        case episodes

        var id: String { rawValue }
    }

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

    private var groups: [PlayGroup] {
        current.playGroups
    }

    private var episodes: [Episode] {
        guard !groups.isEmpty else { return [] }
        return groups[min(groupIndex, groups.count - 1)].episodes
    }

    private var currentEpisode: Episode? {
        guard !episodes.isEmpty else { return nil }
        return episodes[min(episodeIndex, episodes.count - 1)]
    }

    var body: some View {
        ZStack {
            DDVTheme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                InlinePlayerView(
                    model: inlineModel,
                    danmaku: danmaku,
                    onBack: {
                        inlineModel.stop()
                        dismiss()
                    },
                    onFullscreen: {
                        fullscreenActive = true
                        cover = .player(
                            PlaybackRequest(
                                video: current,
                                groupIndex: groupIndex,
                                episodeIndex: episodeIndex,
                                startTime: inlineModel.currentTime
                            )
                        )
                    }
                )
                .frame(height: UIScreen.main.bounds.width * 9 / 16)
                .fullScreenCover(item: $cover, onDismiss: {
                    fullscreenActive = false
                }) { item in
                    switch item {
                    case .player(let request):
                        PlayerView(
                            model: inlineModel,
                            video: request.video,
                            groupIndex: request.groupIndex,
                            episodeIndex: request.episodeIndex,
                            startTime: request.startTime,
                            initialDanmaku: danmaku
                        )
                        .environmentObject(history)
                    case .related(let video):
                        DetailView(video: video)
                            .environmentObject(favorites)
                            .environmentObject(history)
                    }
                }

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 0) {
                        tabBar
                            .alert(isPresented: $showAlert) {
                                Alert(title: Text(alertText), dismissButton: .default(Text("好")))
                            }

                        if selectedTab == 1 {
                            VStack(spacing: 10) {
                                Image(systemName: "bubble.left.and.bubble.right")
                                    .font(.system(size: 34))
                                    .foregroundColor(DDVTheme.textSecondary)
                                Text("暂无讨论，快来抢沙发吧")
                                    .font(.system(size: 13))
                                    .foregroundColor(DDVTheme.textSecondary)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.top, 60)
                        } else {
                            titleSection
                            actionRow
                            episodesSection
                            dividerSection
                            infoSection
                            castSection
                            relatedSection
                        }
                    }
                    .padding(.bottom, 30)
                }
                .simultaneousGesture(
                    DragGesture(minimumDistance: 30)
                        .onEnded { value in
                            if value.translation.width > 90 && abs(value.translation.height) < 70 {
                                inlineModel.stop()
                                dismiss()
                            }
                        }
                )
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            Task { await load() }
        }
        .onDisappear {
            if !fullscreenActive {
                inlineModel.stop()
            }
        }
        .sheet(item: $sheet) { item in
            switch item {
            case .source:
                sourceSheet
            case .share:
                ShareSheet(items: ["\(current.name) - 豆豆视频"])
            case .danmaku:
                DanmakuInputSheet { content in
                    sendDanmaku(content)
                }
            case .episodes:
                episodesSheet
            }
        }
    }

    // MARK: - 视频/讨论 Tab

    private var tabBar: some View {
        HStack(spacing: 18) {
            Button {
                selectedTab = 0
            } label: {
                Text("视频")
                    .font(.system(size: 17, weight: selectedTab == 0 ? .bold : .regular))
                    .foregroundColor(selectedTab == 0 ? DDVTheme.textPrimary : DDVTheme.textSecondary)
            }
            .buttonStyle(PlainButtonStyle())

            Button {
                selectedTab = 1
            } label: {
                HStack(spacing: 2) {
                    Text("讨论")
                        .font(.system(size: 17, weight: selectedTab == 1 ? .bold : .regular))
                        .foregroundColor(selectedTab == 1 ? DDVTheme.textPrimary : DDVTheme.textSecondary)
                    Text("0")
                        .font(.system(size: 11))
                        .foregroundColor(DDVTheme.accent)
                        .offset(y: -6)
                }
            }
            .buttonStyle(PlainButtonStyle())

            Spacer()

            Button {
                sheet = .danmaku
            } label: {
                HStack(spacing: 6) {
                    Text("点我发弹幕")
                        .font(.system(size: 12))
                        .foregroundColor(DDVTheme.textSecondary)
                    Image(systemName: "text.bubble")
                        .font(.system(size: 14))
                        .foregroundColor(DDVTheme.accent)
                }
                .padding(.horizontal, 10)
                .frame(height: 30)
                .background(DDVTheme.surface)
                .clipShape(Capsule())
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    // MARK: - 标题

    private var titleSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(current.name)
                    .font(.system(size: 21, weight: .bold))
                    .foregroundColor(DDVTheme.textPrimary)
                    .lineLimit(2)
                Spacer()
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showFullDesc.toggle()
                    }
                } label: {
                    Text("简介 >")
                        .font(.system(size: 13))
                        .foregroundColor(DDVTheme.textSecondary)
                }
                .buttonStyle(PlainButtonStyle())
            }

            Text("播放问题请点“换源”")
                .font(.system(size: 12))
                .foregroundColor(DDVTheme.textSecondary)

            if showFullDesc && !current.content.isEmpty {
                Text(current.content)
                    .font(.system(size: 13))
                    .foregroundColor(DDVTheme.textSecondary)
                    .lineSpacing(3)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 4)
    }

    // MARK: - 操作按钮

    private var actionRow: some View {
        HStack(spacing: 0) {
            actionButton(icon: "arrow.triangle.2.circlepath", title: "换源") {
                sheet = .source
            }
            actionButton(icon: "arrow.down.circle", title: "下载") {
                alertText = "下载功能暂未开放"
                showAlert = true
            }
            actionButton(icon: favorites.isFavorite(current) ? "star.fill" : "star", title: "收藏", active: favorites.isFavorite(current)) {
                favorites.toggle(current)
            }
            actionButton(icon: "square.and.arrow.up", title: "分享") {
                sheet = .share
            }
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 8)
    }

    private func actionButton(icon: String, title: String, active: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 22))
                    .foregroundColor(active ? DDVTheme.accent : DDVTheme.textPrimary)
                Text(title)
                    .font(.system(size: 12))
                    .foregroundColor(DDVTheme.textPrimary)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(PlainButtonStyle())
    }

    // MARK: - 选集（横排 + 全部剧集面板）

    private var episodesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("选集")
                    .font(.system(size: 19, weight: .bold))
                    .foregroundColor(DDVTheme.textPrimary)
                Spacer()
                Button {
                    sheet = .episodes
                } label: {
                    HStack(spacing: 2) {
                        Text("共\(episodes.count)集")
                            .font(.system(size: 13))
                            .foregroundColor(DDVTheme.textSecondary)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11))
                            .foregroundColor(DDVTheme.textSecondary)
                    }
                }
                .buttonStyle(PlainButtonStyle())
            }
            .padding(.horizontal, 16)

            if episodes.isEmpty {
                Text("暂无播放地址，请点“换源”")
                    .font(.system(size: 12))
                    .foregroundColor(DDVTheme.textSecondary)
                    .padding(.horizontal, 16)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(episodes.indices, id: \.self) { index in
                            Button {
                                selectEpisode(index)
                            } label: {
                                Text(episodes[index].name)
                                    .font(.system(size: 14, weight: index == episodeIndex ? .semibold : .regular))
                                    .foregroundColor(index == episodeIndex ? DDVTheme.accent : DDVTheme.textPrimary)
                                    .lineLimit(1)
                                    .frame(width: 96, height: 46)
                                    .background(index == episodeIndex ? DDVTheme.chipSelectedBackground : DDVTheme.surface)
                                    .cornerRadius(6)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
        }
    }

    // MARK: - 全部剧集面板

    private var orderedEpisodeIndices: [Int] {
        let sorted = Array(episodes.indices).sorted {
            episodes[$0].name.localizedStandardCompare(episodes[$1].name) == .orderedAscending
        }
        return episodesSorted ? Array(sorted.reversed()) : sorted
    }

    private var episodesSheet: some View {
        ZStack {
            DDVTheme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    Text("全部剧集")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(DDVTheme.textPrimary)
                    Button {
                        episodesSorted.toggle()
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: episodesSorted ? "arrow.down" : "arrow.up")
                                .font(.system(size: 12, weight: .semibold))
                            Text(episodesSorted ? "倒序" : "正序")
                                .font(.system(size: 12, weight: .medium))
                        }
                        .foregroundColor(episodesSorted ? DDVTheme.accent : DDVTheme.textSecondary)
                    }
                    .buttonStyle(PlainButtonStyle())

                    Spacer()

                    Button {
                        sheet = nil
                    } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(DDVTheme.textSecondary)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)

                Rectangle()
                    .fill(Color.black.opacity(0.06))
                    .frame(height: 0.5)

                if episodes.isEmpty {
                    Text("暂无剧集")
                        .font(.system(size: 13))
                        .foregroundColor(DDVTheme.textSecondary)
                        .padding(.top, 40)
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                            ForEach(orderedEpisodeIndices, id: \.self) { index in
                                Button {
                                    selectEpisode(index)
                                    sheet = nil
                                } label: {
                                    Text(episodes[index].name)
                                        .font(.system(size: 15, weight: index == episodeIndex ? .semibold : .regular))
                                        .foregroundColor(index == episodeIndex ? DDVTheme.accent : DDVTheme.textPrimary)
                                        .lineLimit(1)
                                        .frame(maxWidth: .infinity)
                                        .frame(height: 52)
                                        .background(index == episodeIndex ? DDVTheme.chipSelectedBackground : DDVTheme.surface)
                                        .cornerRadius(6)
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 12)
                        .padding(.bottom, 24)
                    }
                }
            }
        }
    }

    private var dividerSection: some View {
        HStack(spacing: 8) {
            Rectangle()
                .fill(Color.black.opacity(0.08))
                .frame(height: 1)
            Image(systemName: "chevron.left.2")
                .font(.system(size: 10))
                .foregroundColor(DDVTheme.accent)
            Text("详情介绍")
                .font(.system(size: 13))
                .foregroundColor(DDVTheme.textSecondary)
            Image(systemName: "chevron.right.2")
                .font(.system(size: 10))
                .foregroundColor(DDVTheme.accent)
            Rectangle()
                .fill(Color.black.opacity(0.08))
                .frame(height: 1)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 18)
    }

    // MARK: - 作品信息 / 演职人员

    private var infoSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle("作品信息")
            HStack(alignment: .top, spacing: 0) {
                infoColumn("年代：", current.year)
                infoColumn("地区：", current.area)
            }
            HStack(alignment: .top, spacing: 0) {
                infoColumn("类型：", current.typeName)
                infoColumn("语言：", current.lang ?? "")
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 14)
    }

    private var castSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("演职人员")
            if !current.director.isEmpty {
                HStack(alignment: .top, spacing: 0) {
                    Text("导演：")
                        .font(.system(size: 13))
                        .foregroundColor(DDVTheme.textSecondary)
                    Text(current.director)
                        .font(.system(size: 13))
                        .foregroundColor(DDVTheme.textPrimary)
                }
            }
            if !current.actor.isEmpty {
                HStack(alignment: .top, spacing: 0) {
                    Text("主演：")
                        .font(.system(size: 13))
                        .foregroundColor(DDVTheme.textSecondary)
                    Text(current.actor)
                        .font(.system(size: 13))
                        .foregroundColor(DDVTheme.textPrimary)
                }
            }
            if !current.content.isEmpty {
                Text(current.content)
                    .font(.system(size: 13))
                    .foregroundColor(DDVTheme.textSecondary)
                    .lineSpacing(3)
                    .padding(.top, 4)
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 14)
    }

    private func sectionTitle(_ title: String) -> some View {
        HStack(spacing: 6) {
            Rectangle()
                .fill(DDVTheme.accent)
                .frame(width: 3, height: 16)
            Text(title)
                .font(.system(size: 17, weight: .bold))
                .foregroundColor(DDVTheme.textPrimary)
        }
    }

    private func infoColumn(_ label: String, _ value: String) -> some View {
        HStack(alignment: .top, spacing: 0) {
            Text(label)
                .font(.system(size: 13))
                .foregroundColor(DDVTheme.textSecondary)
            Text(value.isEmpty ? "未知" : value)
                .font(.system(size: 13))
                .foregroundColor(DDVTheme.textPrimary)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - 猜你喜欢

    @ViewBuilder
    private var relatedSection: some View {
        if !related.isEmpty {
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
            .padding(.top, 4)
        }
    }

    // MARK: - 选择播放源

    private var sourceSheet: some View {
        ZStack {
            DDVTheme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                Text("选择播放源")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(DDVTheme.textPrimary)
                    .padding(.vertical, 14)

                Rectangle()
                    .fill(Color.black.opacity(0.06))
                    .frame(height: 0.5)

                if groups.isEmpty {
                    Text("暂无可用播放源")
                        .font(.system(size: 13))
                        .foregroundColor(DDVTheme.textSecondary)
                        .padding(.top, 40)
                } else {
                    ScrollView {
                        VStack(spacing: 0) {
                            ForEach(groups.indices, id: \.self) { index in
                                Button {
                                    selectGroup(index)
                                } label: {
                                    VStack(spacing: 4) {
                                        Text(groups[index].name)
                                            .font(.system(size: 16, weight: index == groupIndex ? .semibold : .regular))
                                            .foregroundColor(index == groupIndex ? DDVTheme.accent : DDVTheme.textPrimary)
                                        Text("共\(groups[index].episodes.count)集")
                                            .font(.system(size: 12))
                                            .foregroundColor(DDVTheme.textSecondary)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                }
                                .buttonStyle(PlainButtonStyle())

                                Rectangle()
                                    .fill(Color.black.opacity(0.05))
                                    .frame(height: 0.5)
                                    .padding(.leading, 16)
                            }
                        }
                    }
                }
            }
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
                let eps = copy.playGroups[groupIndex].episodes
                if !eps.isEmpty {
                    episodeIndex = min(historyItem.episodeIndex, eps.count - 1)
                }
            } else if !copy.playGroups.isEmpty {
                groupIndex = 0
                episodeIndex = preferredEpisodeIndex(in: copy.playGroups[0])
            }
        }

        if !started {
            started = true
            playCurrent()
        }

        if related.isEmpty {
            let result = try? await VideoAPI.list(type: VideoAPI.movieType, page: 1)
            if let items = result?.items {
                related = Array(items.filter { $0.id != video.id }.prefix(6))
            }
        }
    }

    private func preferredEpisodeIndex(in group: PlayGroup) -> Int {
        if let index = group.episodes.firstIndex(where: { $0.name.localizedCaseInsensitiveContains("4k") }) {
            return index
        }
        return 0
    }

    private func playCurrent() {
        guard let episode = currentEpisode else { return }
        history.record(current, groupIndex: groupIndex, episodeIndex: episodeIndex)
        inlineModel.load(urlString: episode.url, startAt: 0)
        loadDanmaku(for: episode)
    }

    private func loadDanmaku(for episode: Episode) {
        danmakuTask += 1
        let token = danmakuTask
        let title = current.name
        let episodeName = episode.name
        Task { @MainActor in
            let comments = await DanmakuService.fetchComments(title: title, episode: episodeName)
            guard token == danmakuTask else { return }
            danmaku = comments
        }
    }

    private func sendDanmaku(_ content: String) {
        let comment = DanmakuComment(
            id: UUID().uuidString,
            time: inlineModel.currentTime + 0.3,
            text: content,
            color: 16777215
        )
        danmaku.append(comment)
        danmaku.sort { $0.time < $1.time }
    }

    private func selectEpisode(_ index: Int) {
        guard index != episodeIndex, index < episodes.count else { return }
        episodeIndex = index
        playCurrent()
    }

    private func selectGroup(_ index: Int) {
        guard index < groups.count else { return }
        groupIndex = index
        episodeIndex = preferredEpisodeIndex(in: groups[index])
        sheet = nil
        playCurrent()
    }
}
