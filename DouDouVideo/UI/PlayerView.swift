import SwiftUI
import AVKit
import AVFoundation
import Combine

/// 全屏播放页：AVPlayer + 原生控制条 + 画中画
struct PlayerView: View {
    let channel: Channel

    @EnvironmentObject private var favorites: FavoritesStore
    @EnvironmentObject private var history: HistoryStore
    @Environment(\.dismiss) private var dismiss
    @StateObject private var model = PlayerModel()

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
            history.record(channel)
            model.load(urlString: channel.url)
        }
        .onDisappear {
            model.stop()
        }
    }

    private var overlay: some View {
        VStack(spacing: 0) {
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
                    Text(channel.name)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    Text(channel.group)
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.65))
                        .lineLimit(1)
                }

                Spacer()

                Button {
                    favorites.toggle(channel)
                } label: {
                    Image(systemName: favorites.isFavorite(channel) ? "star.fill" : "star")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(favorites.isFavorite(channel) ? DDVTheme.accent : .white)
                        .frame(width: 38, height: 38)
                        .background(Color.black.opacity(0.45))
                        .clipShape(Circle())
                }
                .buttonStyle(PlainButtonStyle())
            }
            .padding(.horizontal, 14)
            .padding(.top, 6)

            Spacer()

            if model.failed {
                VStack(spacing: 12) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 30))
                        .foregroundColor(DDVTheme.accent)
                    Text("播放失败，请换一条线路或稍后重试")
                        .font(.system(size: 13))
                        .foregroundColor(.white)
                    Button {
                        model.load(urlString: channel.url)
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
        }
        .padding(.bottom, 90)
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

/// 包装 AVPlayerViewController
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
