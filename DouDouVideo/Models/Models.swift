import Foundation

/// 直播源（一个 M3U/M3U8 播放列表地址）
struct Source: Identifiable, Codable, Hashable {
    var id: String
    var name: String
    var url: String
    var category: String
    var note: String
    var isBuiltin: Bool

    init(
        id: String = UUID().uuidString,
        name: String,
        url: String,
        category: String = "直播源",
        note: String = "",
        isBuiltin: Bool = false
    ) {
        self.id = id
        self.name = name
        self.url = url
        self.category = category
        self.note = note
        self.isBuiltin = isBuiltin
    }
}

/// 频道（播放列表中的一条）
struct Channel: Identifiable, Codable, Hashable {
    var id: String
    var name: String
    var url: String
    var group: String
    var logo: String
    var sourceID: String
    var sourceName: String

    init(
        id: String = UUID().uuidString,
        name: String,
        url: String,
        group: String = "未分组",
        logo: String = "",
        sourceID: String = "",
        sourceName: String = ""
    ) {
        self.id = id
        self.name = name
        self.url = url
        self.group = group
        self.logo = logo
        self.sourceID = sourceID
        self.sourceName = sourceName
    }
}

/// 最近播放记录
struct HistoryItem: Identifiable, Codable, Hashable {
    var id: String { channel.url }
    var channel: Channel
    var playedAt: Date
}
