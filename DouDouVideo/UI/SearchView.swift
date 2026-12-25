import SwiftUI

/// 全局频道搜索
struct SearchView: View {
    @EnvironmentObject private var sourceManager: SourceManager
    @EnvironmentObject private var favorites: FavoritesStore
    @EnvironmentObject private var history: HistoryStore
    @Environment(\.dismiss) private var dismiss

    @State private var query = ""
    @State private var playingChannel: Channel?
    @State private var loadedAll = false

    private var allChannels: [Channel] {
        sourceManager.sources.flatMap { sourceManager.channels(for: $0) }
    }

    private var results: [Channel] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return [] }
        let matched = allChannels.filter {
            $0.name.localizedCaseInsensitiveContains(q) || $0.group.localizedCaseInsensitiveContains(q)
        }
        return Array(matched.prefix(200))
    }

    var body: some View {
        ZStack {
            DDVTheme.background.ignoresSafeArea()
            VStack(spacing: 12) {
                searchHeader

                if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    hintView
                } else if results.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 34))
                            .foregroundColor(DDVTheme.textSecondary)
                        Text("没有找到匹配的频道")
                            .font(.system(size: 14))
                            .foregroundColor(DDVTheme.textSecondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 8) {
                            ForEach(results) { channel in
                                resultRow(channel)
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 24)
                    }
                }
            }
        }
        .onAppear {
            if !loadedAll {
                loadedAll = true
                Task {
                    for source in sourceManager.sources where sourceManager.channels(for: source).isEmpty {
                        await sourceManager.loadChannels(for: source)
                    }
                }
            }
        }
        .fullScreenCover(item: $playingChannel) { channel in
            PlayerView(channel: channel)
                .environmentObject(favorites)
                .environmentObject(history)
        }
    }

    private var searchHeader: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(DDVTheme.textSecondary)
                TextField("", text: $query)
                    .placeholder(when: query.isEmpty) {
                        Text("搜索全部频道")
                            .foregroundColor(DDVTheme.textSecondary)
                    }
                    .foregroundColor(.white)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                if !query.isEmpty {
                    Button {
                        query = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(DDVTheme.textSecondary)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .font(.system(size: 14))
            .padding(.horizontal, 12)
            .frame(height: 40)
            .background(DDVTheme.surface)
            .cornerRadius(10)

            Button("取消") {
                dismiss()
            }
            .foregroundColor(DDVTheme.accent)
            .buttonStyle(PlainButtonStyle())
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
    }

    private var hintView: some View {
        VStack(spacing: 10) {
            Image(systemName: "sparkles")
                .font(.system(size: 34))
                .foregroundColor(DDVTheme.textSecondary)
            Text("输入频道名称或分类开始搜索")
                .font(.system(size: 14))
                .foregroundColor(DDVTheme.textSecondary)
            Text("例如：CCTV、湖南卫视、少儿")
                .font(.system(size: 12))
                .foregroundColor(DDVTheme.textSecondary.opacity(0.8))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func resultRow(_ channel: Channel) -> some View {
        Button {
            history.record(channel)
            playingChannel = channel
        } label: {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(DDVTheme.surfaceLight)
                        .frame(width: 48, height: 48)
                    if !channel.logo.isEmpty, let url = URL(string: channel.logo) {
                        AsyncImage(url: url) { image in
                            image.resizable().scaledToFit()
                        } placeholder: {
                            Image(systemName: "tv")
                                .foregroundColor(DDVTheme.textSecondary)
                        }
                        .frame(width: 36, height: 36)
                    } else {
                        Image(systemName: "tv")
                            .foregroundColor(DDVTheme.textSecondary)
                    }
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(channel.name)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    Text("\(channel.sourceName) · \(channel.group)")
                        .font(.system(size: 11))
                        .foregroundColor(DDVTheme.textSecondary)
                        .lineLimit(1)
                }
                Spacer()
                Image(systemName: "play.circle.fill")
                    .font(.system(size: 22))
                    .foregroundColor(DDVTheme.accent)
            }
            .padding(10)
            .background(DDVTheme.surface)
            .cornerRadius(12)
        }
        .buttonStyle(PlainButtonStyle())
    }
}
