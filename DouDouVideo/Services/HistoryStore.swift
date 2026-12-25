import Foundation
import Combine

/// 观看历史管理
@MainActor
final class HistoryStore: ObservableObject {
    @Published private(set) var items: [HistoryItem] = []

    private let key = "ddv.history.v2"
    private let maxItems = 50

    init() {
        load()
    }

    func record(_ video: VideoItem, groupIndex: Int, episodeIndex: Int) {
        items.removeAll { $0.video.id == video.id }
        items.insert(
            HistoryItem(video: video, groupIndex: groupIndex, episodeIndex: episodeIndex, playedAt: Date()),
            at: 0
        )
        if items.count > maxItems {
            items = Array(items.prefix(maxItems))
        }
        save()
    }

    func item(for video: VideoItem) -> HistoryItem? {
        items.first { $0.video.id == video.id }
    }

    func clear() {
        items = []
        save()
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let list = try? JSONDecoder().decode([HistoryItem].self, from: data) else {
            return
        }
        items = list
    }

    private func save() {
        if let data = try? JSONEncoder().encode(items) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
