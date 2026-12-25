import SwiftUI
import AVKit
import AVFoundation
import Combine

/// 全屏播放页：AVPlayer 原生控制条 + 画中画 + 选集 + 自动下一集
struct PlayerView: View {
    let video: VideoItem

    @EnvironmentObject private var history: HistoryStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var model = PlayerModel()

    @State private var groupIndex: Int
    @State private var episodeIndex: Int
    @State private var showEpisodes = false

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
        ZStack {
            Color.black.ignoresSafeArea()

            PlayerSurface(player: model.player)
                .ignoresSafeArea()

            overlay
        }
        .preferredColorScheme(.dark)
        .onAppear {
            activateAudioSession()
            startPlayback()
        }
        .onDisappear {
            model.stop()
        }
        .onReceive(NotificationCenter.default.publisher(for: .AVPlayerItemDidPlayToEndTime)) { _ in
            playNext()
        }
    }

    // MARK: - 覆盖层

    private var overlay: some View {
        VStack(spacing: 0) {
            topBar
            Spacer()

            if model.failed {
                VStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 30))
                        .foregroundColor(DDVTheme.accent)
                    Text(episodes.isEmpty ? "暂无播放地址，请切换线路" : "播放失败，请切换线路或稍后重试")
                        .font(.system(size: 13))
                        .foregroundColor(.white)
                        .multilineTextAlignment(.center)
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
                }
                .padding(20)
                .background(Color.black.opacity(0.72))
                .cornerRadius(16)
            } else if model.isBuffering {
                HStack(spacing: 8) {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .scaleEffect(0.8)
                    Text("缓冲中…")
                        .font(.system(size: 12))
                        .foregroundColor(.white)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(Color.black.opacity(0.55))
                .cornerRadius(18)
            }

            Spacer()

            if showEpisodes {
                episodePanel
            }
        }
        .padding(.bottom, showEpisodes ? 0 : 86)
    }

    private var topBar: some View {
        HStack(spacing: 10) {
            Button {
                model.stop()
                dismiss()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 38, height: 38)
                    .background(Color.black.opacity(0.45))
                    .clipShape(Circle())
            }
            .buttonStyle(PlainButtonStyle())

            VStack(alignment: .leading, spacing: 2) {
                Text(video.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                if let episode = currentEpisode {
                    Text(episode.name)
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.65))
                        .lineLimit(1)
                }
            }

            Spacer()

            if !episodes.isEmpty {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showEpisodes.toggle()
                    }
                } label: {
                    Text(showEpisodes ? "收起" : "选集")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .frame(height: 34)
                        .background(Color.black.opacity(0.45))
                        .clipShape(Capsule())
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, 6)
    }

    private var episodePanel: some View {
        VStack(alignment: .leading, spacing: 10) {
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
                    .padding(.horizontal, 14)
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
                                .frame(height: 32)
                                .background(index == episodeIndex ? DDVTheme.accent : DDVTheme.surface)
                                .cornerRadius(8)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                .padding(.horizontal, 14)
            }
        }
        .padding(.vertical, 12)
        .background(Color.black.opacity(0.65))
    }

    // MARK: - 播放控制

    private func startPlayback() {
        guard let episode = currentEpisode else {
            model.failed = true
            return
        }
        model.load(urlString: episode.url)
        history.record(video, groupIndex: groupIndex, episodeIndex: episodeIndex)
    }

    private func playNext() {
        guard episodeIndex + 1 < episodes.count else { return }
        episodeIndex += 1
        startPlayback()
    }

    private func activateAudioSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .moviePlayback, options: [])
        try? session.setActive(true)
    }
}

/// AVPlayer 播放逻辑
final class PlayerModel: ObservableObject {
    let player = AVPlayer()

    @Published var isBuffering = false
    @Published var failed = false

    private var timeControlCancellable: AnyCancellable?
    private var itemStatusCancellable: AnyCancellable?

    func load(urlString: String) {
        guard let url = URL(string: urlString) else {
            failed = true
            return
        }

        failed = false
        isBuffering = true

        let item = AVPlayerItem(url: url)
        player.replaceCurrentItem(with: item)
        observeTimeControl()

        itemStatusCancellable = item.publisher(for: \.status)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                guard let self = self else { return }
                switch status {
                case .failed:
                    self.failed = true
                    self.isBuffering = false
                case .readyToPlay:
                    self.failed = false
                default:
                    break
                }
            }

        player.play()
    }

    private func observeTimeControl() {
        if timeControlCancellable != nil { return }
        timeControlCancellable = player.publisher(for: \.timeControlStatus)
            .receive(on: DispatchQueue.main)
            .sink { [weak self] status in
                guard let self = self else { return }
                self.isBuffering = status == .waitingToPlayAtSpecifiedRate
            }
    }

    func stop() {
        player.pause()
        player.replaceCurrentItem(with: nil)
    }

    deinit {
        timeControlCancellable?.cancel()
        itemStatusCancellable?.cancel()
    }
}

/// AVPlayerViewController 包装
struct PlayerSurface: UIViewControllerRepresentable {
    let player: AVPlayer

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controller = AVPlayerViewController()
        controller.player = player
        controller.showsPlaybackControls = true
        controller.allowsPictureInPicturePlayback = true
        controller.videoGravity = .resizeAspect
        controller.updatesNowPlayingInfoCenter = false
        return controller
    }

    func updateUIViewController(_ uiViewController: AVPlayerViewController, context: Context) {
        if uiViewController.player !== player {
            uiViewController.player = player
        }
    }
}
