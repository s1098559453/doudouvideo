import SwiftUI
import AVKit
import AVFoundation
import Combine

/// 全屏播放页：应用内强制横屏 + 拖动快进快退 + 画质选择 + 源选择 + 选集 + 自动下一集
struct PlayerView: View {
    let video: VideoItem

    @EnvironmentObject private var history: HistoryStore
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var model: PlayerModel
    @StateObject private var holder = PlayerControllerHolder()

    @State private var groupIndex: Int
    @State private var episodeIndex: Int
    @State private var activePanel: PlayerPanel?
    @State private var controlsVisible = true
    @State private var rotation: Double = 90
    @State private var isDragging = false
    @State private var sliderValue: Double = 0
    @State private var dragStartTime: Double?
    @State private var hideToken = 0
    @State private var qualityOptions: [QualityOption] = []
    @State private var selectedQualityID: String?
    @State private var preferredQualityHeight: Int?
    @State private var playbackToken = 0
    @State private var autoOriented = false
    @State private var danmaku: [DanmakuComment] = []
    @State private var danmakuTask = 0
    @State private var showDanmaku = true
    @State private var showDanmakuInput = false
    @State private var danmakuInputText = ""
    @State private var startTime: Double
    @State private var playbackRate: Double = 1.0
    @State private var danmakuFontSize: CGFloat = 14
    @State private var danmakuOpacity: Double = 0.9

    init(model: PlayerModel, video: VideoItem, groupIndex: Int, episodeIndex: Int, startTime: Double = 0, initialDanmaku: [DanmakuComment] = []) {
        self.model = model
        self.video = video
        _groupIndex = State(initialValue: groupIndex)
        _episodeIndex = State(initialValue: episodeIndex)
        _startTime = State(initialValue: startTime)
        _danmaku = State(initialValue: initialDanmaku)
    }

    private enum PlayerPanel: String, Identifiable {
        case episodes
        case sources
        case quality
        case speed
        case danmakuSettings

        var id: String { rawValue }
    }

    private var groups: [PlayGroup] {
        video.playGroups
    }

    private var currentGroup: PlayGroup? {
        guard !groups.isEmpty else { return nil }
        return groups[min(groupIndex, groups.count - 1)]
    }

    private var episodes: [Episode] {
        currentGroup?.episodes ?? []
    }

    private var currentEpisode: Episode? {
        guard !episodes.isEmpty else { return nil }
        return episodes[min(episodeIndex, episodes.count - 1)]
    }

    /// 剧集列表里以画质命名的条目（例如 HD / 4K），视为片源画质选项
    private var qualityEpisodeIndices: [Int] {
        guard episodes.count >= 2, episodes.count <= 8 else { return [] }
        let indices = episodes.indices.filter { QualityParser.isQualityLabel(episodes[$0].name) }
        return indices.count >= 2 ? indices : []
    }

    var body: some View {
        GeometryReader { geo in
            let isPortraitMode = rotation == 0
            let fullW = isPortraitMode ? geo.size.width : max(geo.size.width, geo.size.height)
            let fullH = isPortraitMode ? geo.size.height : min(geo.size.width, geo.size.height)
            ZStack {
                Color.black
                PlayerSurface(player: model.player, holder: holder)
                if showDanmaku {
                    DanmakuOverlay(
                        comments: danmaku,
                        currentTime: model.currentTime,
                        isPlaying: model.isPlaying,
                        fontSize: danmakuFontSize,
                        opacity: danmakuOpacity
                    )
                }
                overlay(width: fullW)
                if showDanmakuInput {
                    danmakuInputPanel
                }
            }
            .frame(width: fullW, height: fullH)
            .rotationEffect(.degrees(rotation))
            .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .background(Color.black.ignoresSafeArea())
        .ignoresSafeArea()
        .preferredColorScheme(.dark)
        .onAppear {
            activateAudioSession()
            if model.player.currentItem == nil {
                startPlayback()
            } else {
                // 与小窗共用同一个播放器：直接续播，不重新加载
                startTime = 0
                sliderValue = model.currentTime
                if model.duration > 0 {
                    autoOriented = true
                    rotation = model.presentationSize.height > model.presentationSize.width ? 0 : 90
                }
            }
            scheduleHide()
        }
        .onReceive(NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime)) { _ in
            playNext()
        }
        .onReceive(model.$currentItemChanged) { _ in
            autoOriented = false
        }
        .onReceive(model.$presentationSize) { size in
            guard !autoOriented, size.width > 0, size.height > 0 else { return }
            autoOriented = true
            // 竖版视频（短剧等）保持竖屏，横版视频自动横屏
            withAnimation(.easeInOut(duration: 0.2)) {
                rotation = size.height > size.width ? 0 : 90
            }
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

    // MARK: - 覆盖层

    private func overlay(width: CGFloat) -> some View {
        ZStack {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture { toggleControls() }
                .gesture(dragGesture(width: width))

            if model.failed {
                errorOverlay
            } else {
                if controlsVisible {
                    centerButton
                }

                if model.isBuffering {
                    bufferingBadge
                }

                if isDragging {
                    seekHUD
                }

                VStack(spacing: 0) {
                    if controlsVisible {
                        topBar
                    }
                    Spacer()
                    if controlsVisible {
                        if activePanel == .sources {
                            sourcePanel
                        } else if activePanel == .quality {
                            qualityPanel
                        } else if activePanel == .episodes {
                            episodePanel
                        } else if activePanel == .speed {
                            speedPanel
                        } else if activePanel == .danmakuSettings {
                            danmakuSettingsPanel
                        }
                        bottomBar
                    }
                }
                .padding(.horizontal, rotation == 0 ? 16 : 24)
                .padding(.top, rotation == 0 ? 46 : 10)
                .padding(.bottom, rotation == 0 ? 26 : 14)
            }
        }
    }

    private func dragGesture(width: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 14)
            .onChanged { value in
                guard !model.failed, model.duration > 0 else { return }
                if dragStartTime == nil {
                    dragStartTime = sliderValue
                    controlsVisible = true
                    activePanel = nil
                }
                let base = dragStartTime ?? 0
                let delta = Double(value.translation.width / max(width, 1)) * 120
                let target = min(max(base + delta, 0), model.duration)
                sliderValue = target
                isDragging = true
            }
            .onEnded { _ in
                guard isDragging else { return }
                model.seek(to: sliderValue)
                isDragging = false
                dragStartTime = nil
                scheduleHide()
            }
    }

    private var seekHUD: some View {
        let forward = sliderValue >= (dragStartTime ?? 0)
        return VStack(spacing: 6) {
            Image(systemName: forward ? "forward.fill" : "backward.fill")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.white)
            HStack(spacing: 6) {
                Text(formatTime(sliderValue))
                    .font(.system(size: 24, weight: .heavy))
                    .foregroundColor(.white)
                    .monospacedDigit()
                Text("/ \(formatTime(model.duration))")
                    .font(.system(size: 13))
                    .foregroundColor(.white.opacity(0.7))
                    .monospacedDigit()
            }
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 14)
        .background(Color.black.opacity(0.62))
        .cornerRadius(16)
    }

    private var topBar: some View {
        HStack(spacing: 8) {
            Button {
                model.stop()
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 34, height: 34)
                    .background(Color.white.opacity(0.14))
                    .clipShape(Circle())
            }
            .buttonStyle(PlainButtonStyle())

            VStack(alignment: .leading, spacing: 1) {
                Text(video.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                if let episode = currentEpisode {
                    Text(episode.name)
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.6))
                        .lineLimit(1)
                }
            }

            Spacer()

            topButton(title: activePanel == .quality ? "收起" : "画质", icon: "sparkles", compact: rotation == 0) {
                togglePanel(.quality)
            }

            if groups.count > 1 {
                topButton(title: activePanel == .sources ? "收起" : "源", icon: "square.stack", compact: rotation == 0) {
                    togglePanel(.sources)
                }
            }

            if !episodes.isEmpty {
                topButton(title: activePanel == .episodes ? "收起" : "选集", icon: "list.bullet", compact: rotation == 0) {
                    togglePanel(.episodes)
                }
            }

            topButton(title: showDanmaku ? "弹幕开" : "弹幕关", icon: "text.bubble", compact: rotation == 0) {
                showDanmaku.toggle()
                scheduleHide()
            }

            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    if rotation == 0 {
                        rotation = 90
                    } else if rotation == 90 {
                        rotation = -90
                    } else {
                        rotation = 0
                    }
                }
                autoOriented = true
                scheduleHide()
            } label: {
                Image(systemName: "arrow.triangle.2.circlepath")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 34, height: 34)
                    .background(Color.white.opacity(0.14))
                    .clipShape(Circle())
            }
            .buttonStyle(PlainButtonStyle())

            if AVPictureInPictureController.isPictureInPictureSupported() {
                Button {
                    holder.startPiP(player: model.player)
                    scheduleHide()
                } label: {
                    Image(systemName: "pip.enter")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 34, height: 34)
                        .background(Color.white.opacity(0.14))
                        .clipShape(Circle())
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
    }

    private func topButton(title: String, icon: String, compact: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                if !compact {
                    Text(title)
                }
            }
            .font(.system(size: 12, weight: .semibold))
            .foregroundColor(.white)
            .padding(.horizontal, compact ? 9 : 12)
            .frame(height: 34)
            .background(Color.white.opacity(0.14))
            .clipShape(Capsule())
        }
        .buttonStyle(PlainButtonStyle())
    }

    private var centerButton: some View {
        Button {
            model.togglePlay()
            scheduleHide()
        } label: {
            Image(systemName: model.isPlaying ? "pause.fill" : "play.fill")
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(.white)
                .frame(width: 62, height: 62)
                .background(Color.black.opacity(0.45))
                .clipShape(Circle())
        }
        .buttonStyle(PlainButtonStyle())
    }

    private var bufferingBadge: some View {
        VStack(spacing: 8) {
            ProgressView()
                .progressViewStyle(.circular)
                .scaleEffect(1.0)
            Text("缓冲中…")
                .font(.system(size: 12))
                .foregroundColor(.white.opacity(0.85))
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        .background(Color.black.opacity(0.55))
        .cornerRadius(14)
    }

    private var errorOverlay: some View {
        VStack(spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 30))
                .foregroundColor(DDVTheme.accent)
            Text(episodes.isEmpty ? "暂无播放地址，请切换线路" : "播放失败，请切换线路或稍后重试")
                .font(.system(size: 13))
                .foregroundColor(.white)
                .multilineTextAlignment(.center)
            HStack(spacing: 12) {
                if currentEpisode != nil {
                    Button {
                        startPlayback()
                    } label: {
                        Text("重试")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 8)
                            .background(DDVTheme.accent)
                            .cornerRadius(18)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
                Button {
                    model.stop()
                    dismiss()
                } label: {
                    Text("返回")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 8)
                        .background(Color.white.opacity(0.18))
                        .cornerRadius(18)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(22)
        .background(Color.black.opacity(0.72))
        .cornerRadius(16)
    }

    private var bottomBar: some View {
        VStack(spacing: 6) {
            HStack(spacing: 10) {
                Text(formatTime(sliderValue))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white.opacity(0.85))
                    .monospacedDigit()
                    .frame(width: 46, alignment: .trailing)

                Slider(
                    value: $sliderValue,
                    in: 0...max(model.duration, 1),
                    onEditingChanged: { editing in
                        isDragging = editing
                        if !editing {
                            model.seek(to: sliderValue)
                            scheduleHide()
                        }
                    }
                )
                .accentColor(DDVTheme.accent)

                Text(formatTime(model.duration))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.white.opacity(0.85))
                    .monospacedDigit()
                    .frame(width: 46, alignment: .leading)
            }

            HStack(spacing: 14) {
                Button {
                    playPrevious()
                } label: {
                    Image(systemName: "backward.end.fill")
                        .font(.system(size: 15))
                        .foregroundColor(episodeIndex > 0 ? .white : .white.opacity(0.3))
                }
                .buttonStyle(PlainButtonStyle())
                .disabled(episodeIndex <= 0)

                Button {
                    model.togglePlay()
                    scheduleHide()
                } label: {
                    Image(systemName: model.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                }
                .buttonStyle(PlainButtonStyle())

                Button {
                    playNext()
                } label: {
                    Image(systemName: "forward.end.fill")
                        .font(.system(size: 15))
                        .foregroundColor(episodeIndex + 1 < episodes.count ? .white : .white.opacity(0.3))
                }
                .buttonStyle(PlainButtonStyle())
                .disabled(episodeIndex + 1 >= episodes.count)

                Spacer()

                bottomTextButton(title: String(format: "%gx", playbackRate)) {
                    togglePanel(.speed)
                }

                bottomTextButton(title: "片头/尾") {
                    skipOutro()
                }

                Button {
                    danmakuInputText = ""
                    showDanmakuInput = true
                    controlsVisible = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "text.bubble")
                        Text("发弹幕")
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .frame(height: 28)
                    .background(Color.white.opacity(0.16))
                    .clipShape(Capsule())
                }
                .buttonStyle(PlainButtonStyle())

                Button {
                    togglePanel(.danmakuSettings)
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 28, height: 28)
                        .background(Color.white.opacity(0.16))
                        .clipShape(Circle())
                }
                .buttonStyle(PlainButtonStyle())

                if !episodes.isEmpty {
                    Text("\(episodeIndex + 1)/\(episodes.count)")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white.opacity(0.75))
                        .monospacedDigit()
                }
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.black.opacity(0.45))
        .cornerRadius(14)
    }

    // MARK: - 底部小按钮 / 倍速 / 弹幕设置

    private func bottomTextButton(title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 8)
                .frame(height: 28)
                .background(Color.white.opacity(0.16))
                .clipShape(Capsule())
        }
        .buttonStyle(PlainButtonStyle())
    }

    private var speedPanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("倍速播放")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.white)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach([0.5, 0.75, 1.0, 1.25, 1.5, 2.0], id: \.self) { rate in
                        Button {
                            selectRate(rate)
                        } label: {
                            Text(String(format: "%gx", rate))
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(playbackRate == rate ? .white : DDVTheme.textSecondary)
                                .padding(.horizontal, 12)
                                .frame(height: 30)
                                .background(playbackRate == rate ? DDVTheme.accent : DDVTheme.surface)
                                .cornerRadius(8)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
            }
        }
        .padding(12)
        .background(Color.black.opacity(0.62))
        .cornerRadius(12)
        .padding(.bottom, 8)
    }

    private var danmakuSettingsPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("弹幕设置")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.white)

            HStack(spacing: 8) {
                Text("字号")
                    .font(.system(size: 12))
                    .foregroundColor(DDVTheme.textSecondary)
                ForEach([12.0, 14.0, 18.0], id: \.self) { size in
                    Button {
                        danmakuFontSize = CGFloat(size)
                    } label: {
                        Text(size == 12 ? "小" : (size == 14 ? "中" : "大"))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(danmakuFontSize == CGFloat(size) ? .white : DDVTheme.textSecondary)
                            .padding(.horizontal, 12)
                            .frame(height: 28)
                            .background(danmakuFontSize == CGFloat(size) ? DDVTheme.accent : DDVTheme.surface)
                            .cornerRadius(8)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }

            HStack(spacing: 8) {
                Text("透明")
                    .font(.system(size: 12))
                    .foregroundColor(DDVTheme.textSecondary)
                ForEach([0.4, 0.7, 1.0], id: \.self) { value in
                    Button {
                        danmakuOpacity = value
                    } label: {
                        Text(value == 0.4 ? "低" : (value == 0.7 ? "中" : "高"))
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(danmakuOpacity == value ? .white : DDVTheme.textSecondary)
                            .padding(.horizontal, 12)
                            .frame(height: 28)
                            .background(danmakuOpacity == value ? DDVTheme.accent : DDVTheme.surface)
                            .cornerRadius(8)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
        }
        .padding(12)
        .background(Color.black.opacity(0.62))
        .cornerRadius(12)
        .padding(.bottom, 8)
    }

    private func selectRate(_ rate: Double) {
        playbackRate = rate
        model.setRate(rate)
        activePanel = nil
        scheduleHide()
    }

    private func skipOutro() {
        guard model.duration > 5 else { return }
        if model.duration - model.currentTime < 120 {
            playNext()
        } else {
            model.seek(to: min(model.currentTime + 85, model.duration - 2))
        }
        scheduleHide()
    }

    // MARK: - 发弹幕

    private var danmakuInputPanel: some View {
        VStack(spacing: 12) {
            Text("发弹幕")
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.white)
            TextField("说点什么…", text: $danmakuInputText)
                .textFieldStyle(.roundedBorder)
                .frame(width: 260)
            HStack(spacing: 18) {
                Button("取消") {
                    showDanmakuInput = false
                    danmakuInputText = ""
                }
                .foregroundColor(.white.opacity(0.8))

                Button("发送") {
                    let content = danmakuInputText.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !content.isEmpty {
                        danmaku.append(DanmakuComment(id: UUID().uuidString, time: model.currentTime + 0.3, text: content, color: 16777215))
                        danmaku.sort { $0.time < $1.time }
                    }
                    danmakuInputText = ""
                    showDanmakuInput = false
                }
                .foregroundColor(DDVTheme.accent)
            }
            .font(.system(size: 14, weight: .semibold))
        }
        .padding(18)
        .background(Color.black.opacity(0.85))
        .cornerRadius(14)
    }

    // MARK: - 面板

    private var episodePanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("选集")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.white)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(episodes.indices, id: \.self) { index in
                        Button {
                            selectEpisode(index)
                        } label: {
                            Text(episodes[index].name)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(index == episodeIndex ? .white : DDVTheme.textSecondary)
                                .lineLimit(1)
                                .padding(.horizontal, 12)
                                .frame(height: 30)
                                .background(index == episodeIndex ? DDVTheme.accent : DDVTheme.surface)
                                .cornerRadius(8)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
            }
        }
        .padding(12)
        .background(Color.black.opacity(0.62))
        .cornerRadius(12)
        .padding(.bottom, 8)
    }

    private var sourcePanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("播放源（线路）")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.white)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(groups.indices, id: \.self) { index in
                        Button {
                            selectGroup(index)
                        } label: {
                            VStack(spacing: 2) {
                                Text(groups[index].name)
                                    .font(.system(size: 12, weight: .medium))
                                Text("\(groups[index].episodes.count) 集")
                                    .font(.system(size: 10))
                            }
                            .foregroundColor(index == groupIndex ? .white : DDVTheme.textSecondary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(index == groupIndex ? DDVTheme.accent : DDVTheme.surface)
                            .cornerRadius(8)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
            }
        }
        .padding(12)
        .background(Color.black.opacity(0.62))
        .cornerRadius(12)
        .padding(.bottom, 8)
    }

    private var qualityPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("画质选择")
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.white)

            if !qualityOptions.isEmpty {
                Text("清晰度")
                    .font(.system(size: 11))
                    .foregroundColor(DDVTheme.textSecondary)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(qualityOptions) { option in
                            Button {
                                selectQuality(option)
                            } label: {
                                Text(option.label)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(selectedQualityID == option.id ? .white : DDVTheme.textSecondary)
                                    .padding(.horizontal, 12)
                                    .frame(height: 30)
                                    .background(selectedQualityID == option.id ? DDVTheme.accent : DDVTheme.surface)
                                    .cornerRadius(8)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                }
            }

            if !qualityEpisodeIndices.isEmpty {
                Text("片源画质")
                    .font(.system(size: 11))
                    .foregroundColor(DDVTheme.textSecondary)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(qualityEpisodeIndices, id: \.self) { index in
                            Button {
                                selectEpisode(index)
                            } label: {
                                Text(episodes[index].name)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(index == episodeIndex ? .white : DDVTheme.textSecondary)
                                    .padding(.horizontal, 12)
                                    .frame(height: 30)
                                    .background(index == episodeIndex ? DDVTheme.accent : DDVTheme.surface)
                                    .cornerRadius(8)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                }
            }

            if qualityOptions.isEmpty && qualityEpisodeIndices.isEmpty {
                HStack(spacing: 8) {
                    Text("自动")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .frame(height: 30)
                        .background(DDVTheme.accent)
                        .cornerRadius(8)
                    Text("当前线路单一清晰度")
                        .font(.system(size: 11))
                        .foregroundColor(DDVTheme.textSecondary)
                }
            }
        }
        .padding(12)
        .background(Color.black.opacity(0.62))
        .cornerRadius(12)
        .padding(.bottom, 8)
    }

    // MARK: - 控制逻辑

    private func togglePanel(_ panel: PlayerPanel) {
        withAnimation(.easeInOut(duration: 0.2)) {
            activePanel = (activePanel == panel) ? nil : panel
        }
        controlsVisible = true
        scheduleHide()
    }

    private func toggleControls() {
        withAnimation(.easeInOut(duration: 0.2)) {
            controlsVisible.toggle()
            if !controlsVisible {
                activePanel = nil
            }
        }
        if controlsVisible {
            scheduleHide()
        }
    }

    private func scheduleHide() {
        hideToken += 1
        let token = hideToken
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
            if token == hideToken && activePanel == nil && !isDragging {
                withAnimation(.easeInOut(duration: 0.25)) {
                    controlsVisible = false
                }
            }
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

    // MARK: - 播放控制

    private func startPlayback() {
        guard let episode = currentEpisode else {
            model.failed = true
            return
        }

        playbackToken += 1
        let token = playbackToken
        let episodeURL = episode.url
        let resumeAt = startTime
        startTime = 0

        qualityOptions = []
        selectedQualityID = nil
        autoOriented = false
        sliderValue = resumeAt
        history.record(video, groupIndex: groupIndex, episodeIndex: episodeIndex)
        controlsVisible = true
        scheduleHide()

        // 先解析 m3u8 主列表，优先 4K / 最高画质
        Task { @MainActor in
            let options = await QualityParser.fetchQualities(episodeURL: episodeURL)
            guard token == playbackToken else { return }
            qualityOptions = options
            let chosen = preferredQuality(from: options) ?? options.first
            let playURL = chosen?.url ?? episodeURL
            selectedQualityID = chosen?.id
            model.load(urlString: playURL, startAt: resumeAt)
        }

        // 加载弹幕
        danmakuTask += 1
        let dmToken = danmakuTask
        let title = video.name
        let episodeName = episode.name
        Task { @MainActor in
            let comments = await DanmakuService.fetchComments(title: title, episode: episodeName)
            guard dmToken == danmakuTask else { return }
            danmaku = comments
        }
    }

    private func preferredQuality(from options: [QualityOption]) -> QualityOption? {
        if let height = preferredQualityHeight, let matched = options.first(where: { $0.height == height }) {
            return matched
        }
        return options.first
    }

    private func preferredEpisodeIndex(in group: PlayGroup) -> Int {
        if let index = group.episodes.firstIndex(where: { $0.name.localizedCaseInsensitiveContains("4k") }) {
            return index
        }
        return 0
    }

    private func selectEpisode(_ index: Int) {
        guard index != episodeIndex, index < episodes.count else { return }
        episodeIndex = index
        activePanel = nil
        startPlayback()
    }

    private func selectGroup(_ index: Int) {
        guard index != groupIndex, index < groups.count else { return }
        groupIndex = index
        episodeIndex = preferredEpisodeIndex(in: groups[index])
        activePanel = nil
        startPlayback()
    }

    private func selectQuality(_ option: QualityOption) {
        let resume = model.currentTime
        selectedQualityID = option.id
        preferredQualityHeight = option.height
        activePanel = nil
        model.load(urlString: option.url, startAt: resume)
        scheduleHide()
    }

    private func playNext() {
        guard episodeIndex + 1 < episodes.count else { return }
        episodeIndex += 1
        startPlayback()
    }

    private func playPrevious() {
        guard episodeIndex > 0 else { return }
        episodeIndex -= 1
        startPlayback()
    }

    private func activateAudioSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .moviePlayback, options: [])
        try? session.setActive(true)
    }
}

/// 持有播放控制器与画中画控制器
final class PlayerControllerHolder: ObservableObject {
    weak var controller: AVPlayerViewController?
    private var pipController: AVPictureInPictureController?
    private var pipLayer: AVPlayerLayer?

    func startPiP(player: AVPlayer) {
        if pipController == nil {
            let layer = AVPlayerLayer(player: player)
            layer.frame = CGRect(x: 0, y: 0, width: 16, height: 9)
            pipLayer = layer
            pipController = AVPictureInPictureController(playerLayer: layer)
            pipController?.canStartPictureInPictureAutomaticallyFromInline = true
        }
        pipController?.startPictureInPicture()
    }
}

/// AVPlayer 播放逻辑
final class PlayerModel: ObservableObject {
    let player = AVPlayer()

    @Published var isBuffering = false
    @Published var failed = false
    @Published var isPlaying = false
    @Published var currentTime: Double = 0
    @Published var duration: Double = 0
    @Published var presentationSize: CGSize = .zero
    @Published var currentItemChanged = 0

    private var timeControlCancellable: AnyCancellable?
    private var itemStatusCancellable: AnyCancellable?
    private var presentationSizeCancellable: AnyCancellable?
    private var timeObserver: Any?
    private var pendingSeek: Double?
    private var preferredRate: Double = 1.0

    func setRate(_ rate: Double) {
        preferredRate = rate
        if player.timeControlStatus != .paused {
            player.rate = Float(rate)
        }
    }

    func load(urlString: String, startAt: Double = 0) {
        guard let url = URL(string: urlString) else {
            failed = true
            return
        }

        failed = false
        isBuffering = true
        currentTime = startAt
        duration = 0
        pendingSeek = startAt > 0.5 ? startAt : nil
        presentationSize = .zero
        currentItemChanged += 1

        let item = AVPlayerItem(url: url)
        player.replaceCurrentItem(with: item)
        observeTimeControl()
        observeTime()
        observePresentationSize(of: item)

        itemStatusCancellable = item.publisher(for: \.status)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                guard let self = self else { return }
                switch status {
                case .failed:
                    self.failed = true
                    self.isBuffering = false
                    self.isPlaying = false
                case .readyToPlay:
                    self.failed = false
                    if let target = self.pendingSeek {
                        self.pendingSeek = nil
                        let time = CMTime(seconds: target, preferredTimescale: 600)
                        self.player.seek(to: time, toleranceBefore: .zero, toleranceAfter: .zero)
                    }
                default:
                    break
                }
            }

        player.play()
        if preferredRate != 1.0 {
            player.rate = Float(preferredRate)
        }
    }

    private func observePresentationSize(of item: AVPlayerItem) {
        presentationSizeCancellable = item.publisher(for: \.presentationSize)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] size in
                guard let self = self, size.width > 0, size.height > 0 else { return }
                self.presentationSize = size
            }

        // 兜底：部分流 presentationSize 不可靠，直接读视频轨道尺寸（含旋转）
        Task { [weak self] in
            guard let tracks = try? await item.asset.loadTracks(withMediaType: .video),
                  let track = tracks.first else {
                return
            }
            guard let props = try? await track.load(.naturalSize, .preferredTransform) else {
                return
            }
            let transformed = props.0.applying(props.1)
            let size = CGSize(width: abs(transformed.width), height: abs(transformed.height))
            await MainActor.run {
                guard let self = self, size.width > 0, size.height > 0 else { return }
                if self.presentationSize == .zero {
                    self.presentationSize = size
                }
            }
        }
    }

    private func observeTime() {
        if timeObserver != nil { return }
        let interval = CMTime(seconds: 0.25, preferredTimescale: 600)
        timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            guard let self = self else { return }
            let seconds = time.seconds
            if seconds.isFinite {
                self.currentTime = seconds
            }
            if let itemDuration = self.player.currentItem?.duration.seconds, itemDuration.isFinite, itemDuration > 0 {
                self.duration = itemDuration
            }
        }
    }

    private func observeTimeControl() {
        if timeControlCancellable != nil { return }
        timeControlCancellable = player.publisher(for: \.timeControlStatus)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                guard let self = self else { return }
                self.isBuffering = status == .waitingToPlayAtSpecifiedRate
                self.isPlaying = status == .playing || status == .waitingToPlayAtSpecifiedRate
            }
    }

    func togglePlay() {
        if player.timeControlStatus == .paused {
            player.play()
            if preferredRate != 1.0 {
                player.rate = Float(preferredRate)
            }
        } else {
            player.pause()
        }
    }

    func seek(to time: Double) {
        let target = CMTime(seconds: time, preferredTimescale: 600)
        player.seek(to: target, toleranceBefore: .zero, toleranceAfter: .zero)
        currentTime = time
    }

    func stop() {
        player.pause()
        player.replaceCurrentItem(with: nil)
        isPlaying = false
        isBuffering = false
    }

    deinit {
        if let observer = timeObserver {
            player.removeTimeObserver(observer)
        }
        timeControlCancellable?.cancel()
        itemStatusCancellable?.cancel()
        presentationSizeCancellable?.cancel()
    }
}

/// AVPlayerViewController 包装（隐藏原生控制条，使用自定义控制条）
struct PlayerSurface: UIViewControllerRepresentable {
    let player: AVPlayer
    let holder: PlayerControllerHolder

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.player = player
        controller.showsPlaybackControls = false
        controller.allowsPictureInPicturePlayback = true
        controller.videoGravity = .resizeAspect
        controller.updatesNowPlayingInfoCenter = false
        holder.controller = controller
        return controller
    }

    func updateUIViewController(_ uiViewController: AVPlayerViewController, context: Context) {
        if uiViewController.player !== player {
            uiViewController.player = player
        }
        holder.controller = uiViewController
    }
}
