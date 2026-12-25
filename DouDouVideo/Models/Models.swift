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
    var id: String { (base ?? "") + "\(type)" }
    var name: String
    var type: Int
    /// 固定接口线路（如 4K 专区固定走最达资源）；nil 表示跟随当前选中线路
    var base: String? = nil
}

/// 分类分组
struct CategoryGroup: Identifiable, Hashable {
    var id: String { title }
    var title: String
    var subs: [CategorySub]
}

/// 内置频道分类（对应资源站 type_id）
enum VideoCategories {
    static let groups: [CategoryGroup] = [
        CategoryGroup(title: "电影", subs: [
            CategorySub(name: "动作片", type: 6),
            CategorySub(name: "喜剧片", type: 7),
            CategorySub(name: "爱情片", type: 8),
            CategorySub(name: "科幻片", type: 9),
            CategorySub(name: "恐怖片", type: 10),
            CategorySub(name: "剧情片", type: 11),
            CategorySub(name: "战争片", type: 12),
            CategorySub(name: "动画电影", type: 39)
        ]),
        CategoryGroup(title: "电视剧", subs: [
            CategorySub(name: "大陆剧", type: 13),
            CategorySub(name: "欧美剧", type: 14),
            CategorySub(name: "韩剧", type: 15),
            CategorySub(name: "日剧", type: 16),
            CategorySub(name: "港澳剧", type: 17),
            CategorySub(name: "台湾剧", type: 18),
            CategorySub(name: "泰剧", type: 19)
        ]),
        CategoryGroup(title: "综艺", subs: [
            CategorySub(name: "大陆综艺", type: 25),
            CategorySub(name: "日韩综艺", type: 26),
            CategorySub(name: "港台综艺", type: 27),
            CategorySub(name: "欧美综艺", type: 28)
        ]),
        CategoryGroup(title: "动漫", subs: [
            CategorySub(name: "国产动漫", type: 29),
            CategorySub(name: "日韩动漫", type: 30),
            CategorySub(name: "欧美动漫", type: 31)
        ]),
        CategoryGroup(title: "短剧", subs: [
            CategorySub(name: "短剧", type: 54)
        ]),
        CategoryGroup(title: "纪录片", subs: [
            CategorySub(name: "纪录片", type: 20)
        ]),
        CategoryGroup(title: "4K专区", subs: [
            CategorySub(name: "4K电影", type: 62, base: APIPreset.zuida.rawValue)
        ])
    ]

    /// 首页快捷入口
    static let homeChips: [(title: String, groupIndex: Int)] = [
        ("电影", 0), ("电视剧", 1), ("综艺", 2), ("动漫", 3), ("短剧", 4), ("纪录片", 5), ("4K专区", 6)
    ]
}
