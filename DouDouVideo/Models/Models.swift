import Foundation

/// 影视条目
struct VideoItem: Identifiable, Codable, Hashable {
    var id: Int
    var name: String
    var pic: String
    var remarks: String
    var typeName: String
    var year: String
    var area: String
    var lang: String?
    var score: String
    var actor: String
    var director: String
    var content: String
    var playGroups: [PlayGroup]
    /// 该条目来自哪条接口线路（搜索聚合时记录，用于详情/播放时走同一条线路）
    var sourceBase: String?

    init(
        id: Int,
        name: String,
        pic: String = "",
        remarks: String = "",
        typeName: String = "",
        year: String = "",
        area: String = "",
        lang: String? = nil,
        score: String = "",
        actor: String = "",
        director: String = "",
        content: String = "",
        playGroups: [PlayGroup] = [],
        sourceBase: String? = nil
    ) {
        self.id = id
        self.name = name
        self.pic = pic
        self.remarks = remarks
        self.typeName = typeName
        self.year = year
        self.area = area
        self.lang = lang
        self.score = score
        self.actor = actor
        self.director = director
        self.content = content
        self.playGroups = playGroups
        self.sourceBase = sourceBase
    }

    var displayScore: String {
        guard let value = Double(score), value > 0 else { return "" }
        return String(format: "%.1f", value)
    }

    var metaText: String {
        [typeName, year, area].filter { !$0.isEmpty }.joined(separator: " · ")
    }
}

/// 播放线路（一组选集）
struct PlayGroup: Codable, Hashable, Identifiable {
    var id: String { name }
    var name: String
    var episodes: [Episode]
}

/// 单集
struct Episode: Codable, Hashable, Identifiable {
    var id: String { name + "|" + url }
    var name: String
    var url: String
}

/// 观看历史
struct HistoryItem: Identifiable, Codable, Hashable {
    var id: Int { video.id }
    var video: VideoItem
    var groupIndex: Int
    var episodeIndex: Int
    var playedAt: Date
}

/// 分类子项
struct CategorySub: Identifiable, Hashable {
    var id: String { name + "\(type)" }
    var name: String
    var type: Int
}

/// 分类分组
struct CategoryGroup: Identifiable, Hashable {
    var id: String { title }
    var title: String
    var subs: [CategorySub]
}

/// 首页快捷入口（分组顺序在所有线路中保持一致）
enum VideoCategories {
    static let homeChips: [(title: String, groupIndex: Int)] = [
        ("电影", 0), ("剧集", 1), ("综艺", 2), ("动漫", 3), ("短剧", 4), ("纪录片", 5)
    ]
}
