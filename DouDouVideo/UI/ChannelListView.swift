import SwiftUI

/// 某个直播源下的频道列表
struct ChannelListView: View {
    let source: Source

    @EnvironmentObject private var sourceManager: SourceManager
    @EnvironmentObject private var favorites: FavoritesStore
    @EnvironmentObject private var history: HistoryStore

    @State private var query = ""
    @State private var favoritesOnly = false
    @State private var playingChannel: Channel?
    @State private var requested = false

    private var allChannels: [Channel] {
        sourceManager.channels(for: source)
    }

    private var filtered: [Channel] {
        var list = allChannels
        if favoritesOnly {
            list = list.filter { favorites.isFavorite($0) }
        }
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if !q.isEmpty {
            list = list.filter {
                $0.name.localizedCaseInsensitiveContains(q) || $0.group.localizedCaseInsensitiveContains(q)
            }
        }
        return list
    }

    private var isLoading: Bool {
        sourceManager.loadingSourceIDs.contains(source.id)
    }

    private var errorText: String? {
        sourceManager.errors[source.id]
    }

    var body: some View {
        ZStack {
            DDVTheme.background.ignoresSafeArea()
            VStack(spacing: 0) {
                searchBar
                content
            }
        }
        .navigationTitle(source.name)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if !requested {
                requested = true
                Task { await sourceManager.loadChannels(for: source) }
            }
        }
        .fullScreenCover(item: $playingChannel) { channel in
            PlayerView(channel: channel)
                .environmentObject(favorites)
                .environmentObject(history)
        }
    }

    private var searchBar: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(DDVTheme.textSecondary)
                TextField("", text: $query)
                    .placeholder(when: query.isEmpty) {
                        Text("搜索 \(source.name)")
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

            Button {
                favoritesOnly.toggle()
            } label: {
                Image(systemName: favoritesOnly ? "star.fill" : "star")
                    .foregroundColor(favoritesOnly ? DDVTheme.accent : DDVTheme.textSecondary)
                    .frame(width: 40, height: 40)
                    .background(DDVTheme.surface)
                    .cornerRadius(10)
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    @ViewBuilder
    private var content: some View {
        if isLoading && allChannels.isEmpty {
            VStack(spacing: 12) {
                ProgressView()
                    .progressViewStyle(.circular)
                Text("正在加载频道…")
                    .font(.system(size: 13))
                    .foregroundColor(DDVTheme.textSecondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if let errorText = errorText, allChannels.isEmpty {
            VStack(spacing: 14) {
                Image(systemName: "wifi.exclamationmark")
                    .font(.system(size: 38))
                    .foregroundColor(DDVTheme.textSecondary)
                Text("加载失败")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(.white)
                Text(errorText)
                    .font(.system(size: 12))
                    .foregroundColor(DDVTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                Button {
                    Task { await sourceManager.loadChannels(for: source, force: true) }
                } label: {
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
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if filtered.isEmpty {
            VStack(spacing: 10) {
                Image(systemName: favoritesOnly ? "star" : "magnifyingglass")
                    .font(.system(size: 36))
                    .foregroundColor(DDVTheme.textSecondary)
                Text(favoritesOnly ? "还没有收藏频道" : "没有找到匹配的频道")
                    .font(.system(size: 14))
                    .foregroundColor(DDVTheme.textSecondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 8) {
                    ForEach(filtered) { channel in
                        channelRow(channel)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .refreshable {
                await sourceManager.loadChannels(for: source, force: true)
            }
        }
    }

    private func channelRow(_ channel: Channel) -> some View {
        HStack(spacing: 12) {
            Button {
                history.record(channel)
                playingChannel = channel
            } label: {
                HStack(spacing: 12) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(DDVTheme.surfaceLight)
                            .frame(width: 48, height: 48)
                        channelLogo(channel)
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Text(channel.name)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                        Text(channel.group)
                            .font(.system(size: 11))
                            .foregroundColor(DDVTheme.textSecondary)
                            .lineLimit(1)
                    }
                    Spacer()
                    Image(systemName: "play.circle.fill")
                        .font(.system(size: 22))
                        .foregroundColor(DDVTheme.accent)
                }
            }
            .buttonStyle(PlainButtonStyle())

            Button {
                favorites.toggle(channel)
            } label: {
                Image(systemName: favorites.isFavorite(channel) ? "star.fill" : "star")
                    .font(.system(size: 15))
                    .foregroundColor(favorites.isFavorite(channel) ? DDVTheme.accent : DDVTheme.textSecondary)
                    .frame(width: 34, height: 34)
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(10)
        .background(DDVTheme.surface)
        .cornerRadius(12)
    }

    private func channelLogo(_ channel: Channel) -> some View {
        Group {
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
    }
}
