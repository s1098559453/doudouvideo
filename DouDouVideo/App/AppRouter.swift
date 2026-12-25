import Foundation
import Combine

/// 根视图弹出的全屏页面（同一时间只弹一个）
enum AppCover: Identifiable {
    case detail(VideoItem)
    case search

    var id: String {
        switch self {
        case .detail(let video): return "detail-\(video.id)"
        case .search: return "search"
        }
    }
}

/// 全局导航：底部 Tab、详情页 / 搜索页弹层
@MainActor
final class AppRouter: ObservableObject {
    @Published var tab: Int = 0
    @Published var cover: AppCover?

    func openDetail(_ video: VideoItem) {
        cover = .detail(video)
    }

    func openSearch() {
        cover = .search
    }
}

extension Notification.Name {
    /// 切换播放线路后广播
    static let ddvSourceChanged = Notification.Name("ddv.source.changed")
}
