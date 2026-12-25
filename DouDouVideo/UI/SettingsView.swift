import SwiftUI

/// 设置页：数据清理与关于
struct SettingsView: View {
    @EnvironmentObject private var sourceManager: SourceManager
    @EnvironmentObject private var favorites: FavoritesStore
    @EnvironmentObject private var history: HistoryStore
    @Environment(\.dismiss) private var dismiss

    @State private var confirmAction: ConfirmAction?

    private enum ConfirmAction: String, Identifiable {
        case clearHistory
        case clearFavorites
        var id: String { rawValue }
    }

    var body: some View {
        NavigationView {
            List {
                Section(header: Text("数据")) {
                    Button("清空最近播放（\(history.items.count)）") {
                        confirmAction = .clearHistory
                    }
                    Button("清空收藏（\(favorites.channels.count)）") {
                        confirmAction = .clearFavorites
                    }
                    Button("清空频道缓存") {
                        sourceManager.clearChannelCache()
                    }
                }

                Section(header: Text("关于")) {
                    infoRow(title: "版本", value: appVersion)
                    infoRow(title: "作者", value: "曹逗逗")
                    infoRow(title: "设计灵感", value: "CatTV")
                    infoRow(title: "GitHub", value: "s1098559453")
                }

                Section(header: Text("说明")) {
                    Text("豆豆视频只提供播放器与源管理能力，不内置任何视频内容。内置源来自公开网络，如失效可在首页刷新或添加自定义源。")
                        .font(.system(size: 12))
                        .foregroundColor(DDVTheme.textSecondary)
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("关闭") {
                        dismiss()
                    }
                }
            }
            .alert(item: $confirmAction) { action in
                switch action {
                case .clearHistory:
                    return Alert(
                        title: Text("清空最近播放？"),
                        message: Text("清空后无法恢复"),
                        primaryButton: .destructive(Text("清空")) { history.clear() },
                        secondaryButton: .cancel(Text("取消"))
                    )
                case .clearFavorites:
                    return Alert(
                        title: Text("清空收藏？"),
                        message: Text("清空后无法恢复"),
                        primaryButton: .destructive(Text("清空")) { favorites.clear() },
                        secondaryButton: .cancel(Text("取消"))
                    )
                }
            }
        }
    }

    private func infoRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .foregroundColor(.white)
            Spacer()
            Text(value)
                .foregroundColor(DDVTheme.textSecondary)
        }
        .font(.system(size: 14))
    }

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }
}
