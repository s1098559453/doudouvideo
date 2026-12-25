import Foundation
import Combine

/// 最近播放记录管理
@MainActor
final class HistoryStore: ObservableObject {
    @Published private(set) var items: [HistoryItem] = []

    private let key = "ddv.history.v1"
    private let maxItems = 60

    init() {
        load()
    }

    var channels: [Channel] {
        items.map { $0.channel }
    }

    func record(_ channel: Channel) {
        items.removeAll { $0.channel.url == channel.url }
        items.insert(HistoryItem(channel: channel, playedAt: Date()), at: 0)
        if items.count > maxItems {
            items = Array(items.prefix(maxItems))
        }
        save()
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
