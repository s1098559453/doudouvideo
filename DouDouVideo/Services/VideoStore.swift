import Foundation
import Combine

/// 首页数据
@MainActor
final class VideoStore: ObservableObject {
    @Published var featured: [VideoItem] = []
    @Published var hot: [VideoItem] = []
    @Published var latest: [VideoItem] = []
    @Published var recommended: [VideoItem] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    func loadHome(force: Bool = false) async {
        if isLoading { return }
        if !force, !latest.isEmpty { return }

        isLoading = true
        errorMessage = nil
        defer { isLoading = false }

        let latestRes = try? await VideoAPI.list(type: nil, page: 1)
        let hotRes = try? await VideoAPI.list(type: VideoAPI.tvType, page: 1)
        let recRes = try? await VideoAPI.list(type: VideoAPI.movieType, page: 1)

        latest = latestRes?.items ?? []
        hot = hotRes?.items ?? []
        recommended = recRes?.items ?? []
        featured = Array(latest.prefix(5))

        if latest.isEmpty && hot.isEmpty {
            errorMessage = "暂时没有获取到内容，请稍后重试"
        }
    }
}
