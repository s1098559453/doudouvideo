import Foundation
import Combine

/// 收藏管理
@MainActor
final class FavoritesStore: ObservableObject {
    @Published private(set) var videos: [VideoItem] = []

    private let key = "ddv.favorites.v2"

    init() {
        load()
    }

    func isFavorite(_ video: VideoItem) -> Bool {
        videos.contains { $0.id == video.id }
    }

    func toggle(_ video: VideoItem) {
        if let index = videos.firstIndex(where: { $0.id == video.id }) {
            videos.remove(at: index)
        } else {
            videos.insert(video, at: 0)
        }
        save()
    }

    func clear() {
        videos = []
        save()
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let list = try? JSONDecoder().decode([VideoItem].self, from: data) else {
            return
        }
        videos = list
    }

    private func save() {
        if let data = try? JSONEncoder().encode(videos) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
