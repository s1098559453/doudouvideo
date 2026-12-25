import SwiftUI
import AVKit
import AVFoundation
import Combine

/// 全屏播放页：应用内强制横屏 + 自定义控制条 + 选集 + 自动下一集
struct PlayerView: View {
    let video: VideoItem

    @EnvironmentObject private var history: HistoryStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var model = PlayerModel()
    @StateObject private var holder = PlayerControllerHolder()

    @State private var groupIndex: Int
    @State private var episodeIndex: Int
    @State private var showEpisodes = false
    @State private var controlsVisible = true
    @State private var rotation: Double = 90
    @State private var isDragging = false
    @State private var sliderValue: Double = 0
    @State private var hideToken = 0

    init(video: VideoItem, groupIndex: Int, episodeIndex: Int) {
        self.video = video
        _groupIndex = State(initialValue: groupIndex)
        _episodeIndex = State(initialValue: episodeIndex)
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

    var body: some View {
        GeometryReader { geo in
            let fullW = max(geo.size.width, geo.size.height)
            let fullH = min(geo.size.width, geo.size.height)
            ZStack {
                Color.black
                PlayerSurface(player: model.player, holder: holder)
                overlay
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
            startPlayback()
            scheduleHide()
        }
        .onDisappear {
            model.stop()
        }
        .onReceive(NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime)) { _ in
            playNext()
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

    private var overlay: some View {
        ZStack {
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture { toggleControls() }

            if model.failed {
                errorOverlay
            } else {
                if controlsVisible {
                    centerButton
                }

                if model.isBuffering {
                    bufferingBadge
                }

                VStack(spacing: 0) {
                    if controlsVisible {
                        topBar
                    }
                    Spacer()
                    if controlsVisible {
                        if showEpisodes {
                            episodePanel
                        }
                        bottomBar
                    }
                }
                .padding(.horizontal, 24)
                .padding(.top, 10)
                .padding(.bottom, 14)
            }
        }
    }

    private var topBar: some View {
        HStack(spacing: 10) {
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

            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    rotation = rotation == 90 ? -90 : 90
                }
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

            if !episodes.isEmpty {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showEpisodes.toggle()
                    }
                    scheduleHide()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "list.bullet")
                        Text(showEpisodes ? "收起" : "选集")
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .frame(height: 34)
                    .background(Color.white.opacity(0.14))
                    .clipShape(Capsule())
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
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

            HStack(spacing: 22) {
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

    private var episodePanel: some View {
        VStack(alignment: .leading, spacing: 8) {
            if groups.count > 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(groups.indices, id: \.self) { index in
                            Button {
                                guard index != groupIndex else { return }
                                groupIndex = index
                                episodeIndex = 0
                                startPlayback()
                            } label: {
                                Text(groups[index].name)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(index == groupIndex ? .white : DDVTheme.textSecondary)
                                    .padding(.horizontal, 10)
                                    .frame(height: 28)
                                    .background(index == groupIndex ? DDVTheme.accent : DDVTheme.surface)
                                    .cornerRadius(14)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(episodes.indices, id: \.self) { index in
                        Button {
                            guard index != episodeIndex else { return }
                            episodeIndex = index
                            startPlayback()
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
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.black.opacity(0.62))
        .cornerRadius(12)
        .padding(.bottom, 8)
    }

    // MARK: - 控制逻辑

    private func toggleControls() {
        withAnimation(.easeInOut(duration: 0.2)) {
            controlsVisible.toggle()
        }
        if controlsVisible {
            scheduleHide()
        }
    }

    private func scheduleHide() {
        hideToken += 1
        let token = hideToken
        DispatchQueue.main.asyncAfter(deadline: .now() + 4) {
            if token == hideToken {
                withAnimation(.easeInOut(duration: 0.25)) {
                    controlsVisible = false
                    showEpisodes = false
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
        sliderValue = 0
        model.load(urlString: episode.url)
        history.record(video, groupIndex: groupIndex, episodeIndex: episodeIndex)
        controlsVisible = true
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

    private var timeControlCancellable: AnyCancellable?
    private var itemStatusCancellable: AnyCancellable?
    private var timeObserver: Any?

    func load(urlString: String) {
        guard let url = URL(string: urlString) else {
            failed = true
            return
        }

        failed = false
        isBuffering = true
        currentTime = 0
        duration = 0

        let item = AVPlayerItem(url: url)
        player.replaceCurrentItem(with: item)
        observeTimeControl()
        observeTime()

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
                default:
                    break
                }
            }

        player.play()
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
