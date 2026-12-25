import SwiftUI

/// 远程封面图（AsyncImage 封装）
struct PosterImage: View {
    let urlString: String

    var body: some View {
        ZStack {
            DDVTheme.surfaceLight
            if let url = URL(string: urlString), !urlString.isEmpty {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .success(let image):
                        image.resizable().scaledToFill()
                    case .failure:
                        Image(systemName: "film")
                            .font(.system(size: 22))
                            .foregroundColor(DDVTheme.textSecondary)
                    default:
                        ProgressView()
                            .progressViewStyle(.circular)
                            .scaleEffect(0.6)
                    }
                }
            } else {
                Image(systemName: "film")
                    .font(.system(size: 22))
                    .foregroundColor(DDVTheme.textSecondary)
            }
        }
        .clipped()
    }
}

/// 竖版海报卡片（浅色主题，猫猫影视风格）
struct PosterCard: View {
    let video: VideoItem
    let width: CGFloat
    var rank: Int? = nil
    var showTitle: Bool = true

    private var is4K: Bool {
        video.name.localizedCaseInsensitiveContains("4k") || video.remarks.localizedCaseInsensitiveContains("4k")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ZStack(alignment: .topLeading) {
                PosterImage(urlString: video.pic)
                    .frame(width: width, height: width * 1.38)
                    .background(DDVTheme.surfaceLight)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                if let rank = rank {
                    Text("\(rank)")
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundColor(.white)
                        .frame(width: 24, height: 24)
                        .background(rank <= 3 ? DDVTheme.accentPink : Color.black.opacity(0.55))
                        .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .padding(6)
                }

                if is4K {
                    Text("4K")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(DDVTheme.accentPink)
                        .clipShape(Capsule())
                        .padding(6)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }

                if !video.remarks.isEmpty {
                    ZStack(alignment: .bottom) {
                        LinearGradient(
                            colors: [Color.clear, Color.black.opacity(0.72)],
                            startPoint: .center,
                            endPoint: .bottom
                        )
                        Text(video.remarks)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.white)
                            .lineLimit(1)
                            .padding(.horizontal, 6)
                            .padding(.bottom, 5)
                    }
                    .frame(width: width, height: 34)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                }
            }
            .frame(width: width, height: width * 1.38)
            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

            if showTitle {
                Text(video.name)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(DDVTheme.textPrimary)
                    .lineLimit(1)
                    .frame(width: width, alignment: .leading)
            }
        }
    }
}

/// 区块标题
struct SectionHeader: View {
    let title: String
    var subtitle: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(DDVTheme.textPrimary)
            if let subtitle = subtitle {
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundColor(DDVTheme.textSecondary)
            }
            Spacer()
        }
        .padding(.horizontal, 16)
    }
}

/// 加载中
struct LoadingView: View {
    var text: String = "加载中…"

    var body: some View {
        VStack(spacing: 12) {
            ProgressView()
                .progressViewStyle(.circular)
            Text(text)
                .font(.system(size: 13))
                .foregroundColor(DDVTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, minHeight: 260)
    }
}

/// 加载失败
struct ErrorView: View {
    let message: String
    let retry: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Image(systemName: "wifi.exclamationmark")
                .font(.system(size: 38))
                .foregroundColor(DDVTheme.textSecondary)
            Text("加载失败")
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(DDVTheme.textPrimary)
            Text(message)
                .font(.system(size: 12))
                .foregroundColor(DDVTheme.textSecondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            Button(action: retry) {
                Text("重试")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 10)
                    .background(DDVTheme.accent)
                    .cornerRadius(20)
            }
            .buttonStyle(PlainButtonStyle())
        }
        .frame(maxWidth: .infinity, minHeight: 300)
    }
}
