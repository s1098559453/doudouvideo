import Foundation
import Combine

/// 收藏频道管理
@MainActor
final class FavoritesStore: ObservableObject {
    @Published private(set) var channels: [Channel] = []

    private let key = "ddv.favorites.v1"

    init() {
        load()
    }

    func isFavorite(_ channel: Channel) -> Bool {
        channels.contains { $0.url == channel.url }
    }

    func toggle(_ channel: Channel) {
        if let index = channels.firstIndex(where: { $0.url == channel.url }) {
            channels.remove(at: index)
        } else {
            channels.insert(channel, at: 0)
        }
        save()
    }

    func clear() {
        channels = []
        save()
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let list = try? JSONDecoder().decode([Channel].self, from: data) else {
            return
        }
        channels = list
    }

    private func save() {
        if let data = try? JSONEncoder().encode(channels) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
