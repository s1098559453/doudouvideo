import SwiftUI

/// 设置：资源线路、数据清理、关于
struct SettingsView: View {
    @EnvironmentObject private var store: VideoStore
    @EnvironmentObject private var favorites: FavoritesStore
    @EnvironmentObject private var history: HistoryStore

    @State private var selectedBase: String = VideoAPI.baseURL
    @State private var confirmAction: ConfirmAction?

    private enum ConfirmAction: String, Identifiable {
        case clearHistory
        case clearFavorites
        case clearSearch
        var id: String { rawValue }
    }

    var body: some View {
        ZStack {
            DDVTheme.background.ignoresSafeArea()

            List {
                Section(header: Text("播放线路")) {
                    ForEach(APIPreset.allCases) { preset in
                        Button {
                            selectPreset(preset)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(preset.name)
                                        .font(.system(size: 15, weight: .medium))
                                        .foregroundColor(DDVTheme.textPrimary)
                                    Text(preset.note)
                                        .font(.system(size: 11))
                                        .foregroundColor(DDVTheme.textSecondary)
                                }
                                Spacer()
                                if selectedBase == preset.rawValue {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundColor(DDVTheme.accent)
                                }
                            }
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                    Text("切换线路后会自动刷新首页内容；分类页下拉即可刷新。")
                        .font(.system(size: 11))
                        .foregroundColor(DDVTheme.textSecondary)
                }

                Section(header: Text("数据")) {
                    Button("清空观看历史（\(history.items.count)）") {
                        confirmAction = .clearHistory
                    }
                    Button("清空我的收藏（\(favorites.videos.count)）") {
                        confirmAction = .clearFavorites
                    }
                    Button("清空搜索记录") {
                        confirmAction = .clearSearch
                    }
                }

                Section(header: Text("关于")) {
                    infoRow(title: "版本", value: appVersion)
                    infoRow(title: "作者", value: "曹逗逗")
                    infoRow(title: "应用", value: "豆豆视频")
                    infoRow(title: "GitHub", value: "s1098559453")
                }

                Section(header: Text("说明")) {
                    Text("豆豆视频为原创影视聚合播放器，聚合公开网络资源，提供免费观看体验。所有内容均来自第三方公开接口，本应用不存储、不分发任何视频文件。如遇线路失效，可在上方切换线路。")
                        .font(.system(size: 12))
                        .foregroundColor(DDVTheme.textSecondary)
                }
            }
            .listStyle(.insetGrouped)
        }
        .navigationTitle("设置")
        .navigationBarTitleDisplayMode(.inline)
        .alert(item: $confirmAction) { action in
            switch action {
            case .clearHistory:
                return Alert(
                    title: Text("清空观看历史？"),
                    message: Text("清空后无法恢复"),
                    primaryButton: .destructive(Text("清空")) { history.clear() },
                    secondaryButton: .cancel(Text("取消"))
                )
            case .clearFavorites:
                return Alert(
                    title: Text("清空我的收藏？"),
                    message: Text("清空后无法恢复"),
                    primaryButton: .destructive(Text("清空")) { favorites.clear() },
                    secondaryButton: .cancel(Text("取消"))
                )
            case .clearSearch:
                return Alert(
                    title: Text("清空搜索记录？"),
                    message: Text("清空后无法恢复"),
                    primaryButton: .destructive(Text("清空")) {
                        UserDefaults.standard.removeObject(forKey: "ddv.search.keywords")
                    },
                    secondaryButton: .cancel(Text("取消"))
                )
            }
        }
    }

    private func selectPreset(_ preset: APIPreset) {
        selectedBase = preset.rawValue
        VideoAPI.baseURL = preset.rawValue
        NotificationCenter.default.post(name: .ddvSourceChanged, object: nil)
        Task { await store.loadHome(force: true) }
    }

    private func infoRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .foregroundColor(DDVTheme.textPrimary)
            Spacer()
            Text(value)
                .foregroundColor(DDVTheme.textSecondary)
        }
        .font(.system(size: 14))
    }

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "2.0.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }
}
