import Foundation
import Combine

/// 全局导航：底部 Tab、详情页、搜索页、频道分类切换请求
@MainActor
final class AppRouter: ObservableObject {
    @Published var tab: Int = 0
    @Published var detail: VideoItem?
    @Published var showSearch = false
    @Published var channelGroup: Int?
}
