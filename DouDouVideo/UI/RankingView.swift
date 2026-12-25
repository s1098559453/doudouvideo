import SwiftUI

/// 排行榜：热播榜 / 最新榜
struct RankingView: View {
    @EnvironmentObject private var store: VideoStore
    @EnvironmentObject private var router: AppRouter

    @State private var selected = 0

    private var list: [VideoItem] {
        selected == 0 ? store.hot : store.latest
    }

    var body: some View {
        ZStack {
            DDVTheme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack(spacing: 24) {
                    rankTab(title: "热播榜", index: 0)
                    rankTab(title: "最新榜", index: 1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 8)

                if store.isLoading && list.isEmpty {
                    LoadingView(text: "正在加载排行榜…")
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 12) {
                            ForEach(list.indices, id: \.self) { index in
                                Button {
                                    router.openDetail(list[index])
                                } label: {
                                    rankRow(item: list[index], rank: index + 1)
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.top, 4)
                        .padding(.bottom, 96)
                    }
                }
            }
        }
        .onAppear {
            Task { await store.loadHome() }
        }
        .onReceive(NotificationCenter.default.publisher(for: .ddvSourceChanged)) { _ in
            Task { await store.loadHome(force: true) }
        }
    }

    private func rankTab(title: String, index: Int) -> some View {
        Button {
            selected = index
        } label: {
            VStack(spacing: 4) {
                Text(title)
                    .font(.system(size: selected == index ? 19 : 16, weight: selected == index ? .bold : .regular))
                    .foregroundColor(selected == index ? DDVTheme.textPrimary : DDVTheme.textSecondary)
                Capsule()
                    .fill(selected == index ? DDVTheme.accent : Color.clear)
                    .frame(width: 18, height: 3)
            }
        }
        .buttonStyle(PlainButtonStyle())
    }

    private func rankRow(item: VideoItem, rank: Int) -> some View {
        HStack(spacing: 10) {
            Text("\(rank)")
                .font(.system(size: 18, weight: .heavy))
                .foregroundColor(rank <= 3 ? DDVTheme.accentPink : DDVTheme.textSecondary)
                .frame(width: 26, alignment: .center)

            PosterImage(urlString: item.pic)
                .frame(width: 58, height: 80)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))

            VStack(alignment: .leading, spacing: 5) {
                Text(item.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(DDVTheme.textPrimary)
                    .lineLimit(1)
                Text(item.metaText.isEmpty ? item.typeName : item.metaText)
                    .font(.system(size: 12))
                    .foregroundColor(DDVTheme.textSecondary)
                    .lineLimit(1)
                Text(item.remarks.isEmpty ? "免费观看" : item.remarks)
                    .font(.system(size: 11))
                    .foregroundColor(DDVTheme.accent)
                    .lineLimit(1)
            }

            Spacer()

            Image(systemName: "play.circle.fill")
                .font(.system(size: 24))
                .foregroundColor(DDVTheme.accent)
        }
        .padding(10)
        .background(DDVTheme.surface)
        .cornerRadius(12)
    }
}
