import Foundation

/// 内置免费资源线路
enum APIPreset: String, CaseIterable, Identifiable {
    case bdzy = "https://api.apibdzy.com/api.php/provide/vod/"
    case juliang = "https://api.juliang.live/api/provide/vod/"
    case zy360 = "https://360zy.com/api.php/provide/vod/"
    case modu = "https://caiji.moduapi.cc/api.php/provide/vod/"

    var id: String { rawValue }

    var name: String {
        switch self {
        case .bdzy: return "暴风资源"
        case .juliang: return "聚量资源"
        case .zy360: return "360资源"
        case .modu: return "魔都资源"
        }
    }

    var note: String {
        switch self {
        case .bdzy: return "推荐 · 资源全 · 支持搜索"
        case .juliang: return "备用 · 线路稳定 · 支持搜索"
        case .zy360: return "备用 · 更新快 · 支持搜索"
        case .modu: return "备用 · 资源多 · 支持搜索"
        }
    }

    /// 该线路的分类（各线路 type_id 不同）
    var categories: [CategoryGroup] {
        switch self {
        case .bdzy:
            return [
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
                CategoryGroup(title: "剧集", subs: [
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
                ])
            ]
        case .juliang:
            return [
                CategoryGroup(title: "电影", subs: [
                    CategorySub(name: "动作片", type: 101),
                    CategorySub(name: "喜剧片", type: 102),
                    CategorySub(name: "爱情片", type: 103),
                    CategorySub(name: "科幻片", type: 104),
                    CategorySub(name: "恐怖片", type: 105),
                    CategorySub(name: "剧情片", type: 106),
                    CategorySub(name: "战争片", type: 112),
                    CategorySub(name: "动画片", type: 116)
                ]),
                CategoryGroup(title: "剧集", subs: [
                    CategorySub(name: "内地剧", type: 201),
                    CategorySub(name: "香港剧", type: 202),
                    CategorySub(name: "台湾剧", type: 203),
                    CategorySub(name: "韩剧", type: 204),
                    CategorySub(name: "日剧", type: 205),
                    CategorySub(name: "欧美剧", type: 206),
                    CategorySub(name: "东南亚剧", type: 207)
                ]),
                CategoryGroup(title: "综艺", subs: [
                    CategorySub(name: "大陆综艺", type: 401),
                    CategorySub(name: "香港综艺", type: 402),
                    CategorySub(name: "台湾综艺", type: 403),
                    CategorySub(name: "韩国综艺", type: 404),
                    CategorySub(name: "日本综艺", type: 405),
                    CategorySub(name: "欧美综艺", type: 406)
                ]),
                CategoryGroup(title: "动漫", subs: [
                    CategorySub(name: "中国动漫", type: 301),
                    CategorySub(name: "日本动漫", type: 302),
                    CategorySub(name: "欧美动漫", type: 303),
                    CategorySub(name: "韩国动漫", type: 304),
                    CategorySub(name: "少儿动漫", type: 305),
                    CategorySub(name: "动画电影", type: 306)
                ]),
                CategoryGroup(title: "短剧", subs: [
                    CategorySub(name: "古装仙侠短剧", type: 501),
                    CategorySub(name: "年代穿越短剧", type: 502),
                    CategorySub(name: "脑洞悬疑短剧", type: 503),
                    CategorySub(name: "现代都市短剧", type: 504),
                    CategorySub(name: "女频恋爱短剧", type: 505),
                    CategorySub(name: "反转爽剧", type: 506)
                ]),
                CategoryGroup(title: "纪录片", subs: [
                    CategorySub(name: "纪录片", type: 115),
                    CategorySub(name: "纪录剧集", type: 208)
                ])
            ]
        case .zy360:
            return [
                CategoryGroup(title: "电影", subs: [
                    CategorySub(name: "动作片", type: 6),
                    CategorySub(name: "喜剧片", type: 7),
                    CategorySub(name: "爱情片", type: 8),
                    CategorySub(name: "科幻片", type: 9),
                    CategorySub(name: "恐怖片", type: 10),
                    CategorySub(name: "剧情片", type: 11),
                    CategorySub(name: "战争片", type: 12),
                    CategorySub(name: "惊悚片", type: 20),
                    CategorySub(name: "悬疑片", type: 24)
                ]),
                CategoryGroup(title: "剧集", subs: [
                    CategorySub(name: "国产剧", type: 13),
                    CategorySub(name: "香港剧", type: 14),
                    CategorySub(name: "韩国剧", type: 15),
                    CategorySub(name: "欧美剧", type: 16),
                    CategorySub(name: "台湾剧", type: 30),
                    CategorySub(name: "日本剧", type: 31),
                    CategorySub(name: "海外剧", type: 32),
                    CategorySub(name: "泰国剧", type: 33)
                ]),
                CategoryGroup(title: "综艺", subs: [
                    CategorySub(name: "大陆综艺", type: 34),
                    CategorySub(name: "港台综艺", type: 35),
                    CategorySub(name: "日韩综艺", type: 36),
                    CategorySub(name: "欧美综艺", type: 37)
                ]),
                CategoryGroup(title: "动漫", subs: [
                    CategorySub(name: "国产动漫", type: 38),
                    CategorySub(name: "欧美动漫", type: 39),
                    CategorySub(name: "日韩动漫", type: 40)
                ]),
                CategoryGroup(title: "短剧", subs: [
                    CategorySub(name: "爽文短剧", type: 46),
                    CategorySub(name: "现代都市", type: 47),
                    CategorySub(name: "脑洞悬疑", type: 48),
                    CategorySub(name: "年代穿越", type: 49),
                    CategorySub(name: "古装仙侠", type: 50),
                    CategorySub(name: "反转爽剧", type: 51)
                ]),
                CategoryGroup(title: "纪录片", subs: [
                    CategorySub(name: "纪录片", type: 27)
                ])
            ]
        case .modu:
            return [
                CategoryGroup(title: "电影", subs: [
                    CategorySub(name: "动作片", type: 10),
                    CategorySub(name: "喜剧片", type: 11),
                    CategorySub(name: "爱情片", type: 12),
                    CategorySub(name: "科幻片", type: 13),
                    CategorySub(name: "恐怖片", type: 14),
                    CategorySub(name: "剧情片", type: 15),
                    CategorySub(name: "战争片", type: 16),
                    CategorySub(name: "惊悚片", type: 17)
                ]),
                CategoryGroup(title: "剧集", subs: [
                    CategorySub(name: "国产剧", type: 26),
                    CategorySub(name: "香港剧", type: 27),
                    CategorySub(name: "韩国剧", type: 28),
                    CategorySub(name: "欧美剧", type: 29),
                    CategorySub(name: "台湾剧", type: 30),
                    CategorySub(name: "日本剧", type: 31),
                    CategorySub(name: "海外剧", type: 32),
                    CategorySub(name: "泰国剧", type: 33)
                ]),
                CategoryGroup(title: "综艺", subs: [
                    CategorySub(name: "大陆综艺", type: 34),
                    CategorySub(name: "港台综艺", type: 35),
                    CategorySub(name: "日韩综艺", type: 36),
                    CategorySub(name: "欧美综艺", type: 37)
                ]),
                CategoryGroup(title: "动漫", subs: [
                    CategorySub(name: "国产动漫", type: 1),
                    CategorySub(name: "日韩动漫", type: 2),
                    CategorySub(name: "欧美动漫", type: 3),
                    CategorySub(name: "港台动漫", type: 4),
                    CategorySub(name: "动漫电影", type: 5)
                ]),
                CategoryGroup(title: "短剧", subs: [
                    CategorySub(name: "短剧", type: 38)
                ]),
                CategoryGroup(title: "纪录片", subs: [
                    CategorySub(name: "记录片", type: 24)
                ])
            ]
        }
    }
}

enum VideoAPIError: LocalizedError {
    case invalidURL
    case badResponse
    case empty

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "接口地址无效"
        case .badResponse: return "接口请求失败，请稍后重试"
        case .empty: return "没有获取到内容"
        }
    }
}

/// 免费影视资源接口客户端（苹果 CMS 通用格式）
enum VideoAPI {
    static let baseKey = "ddv.api.base"

    static var baseURL: String {
        get { UserDefaults.standard.string(forKey: baseKey) ?? APIPreset.bdzy.rawValue }
        set { UserDefaults.standard.set(newValue, forKey: baseKey) }
    }

    /// 当前选中线路的分类
    static var categories: [CategoryGroup] {
        APIPreset(rawValue: baseURL)?.categories ?? APIPreset.bdzy.categories
    }

    /// 当前线路的电影子分类（用于相关推荐）
    static var movieType: Int? {
        categories.first(where: { $0.title == "电影" })?.subs.first?.type
    }

    /// 当前线路的剧集子分类（用于热播榜）
    static var tvType: Int? {
        categories.first(where: { $0.title == "剧集" })?.subs.first?.type
    }

    struct ListResult {
        var items: [VideoItem]
        var page: Int
        var pageCount: Int
    }

    static func list(type: Int?, page: Int, base: String? = nil) async throws -> ListResult {
        var query = "ac=videolist&pg=\(page)"
        if let type = type {
            query += "&t=\(type)"
        }
        return try await requestList(query: query, base: base)
    }

    /// 搜索：默认聚合全部线路（当前线路优先）；可传 bases 限定线路
    static func search(keyword: String, page: Int = 1, bases: [String]? = nil) async throws -> ListResult {
        let trimmed = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return ListResult(items: [], page: 1, pageCount: 1)
        }

        let selected = baseURL
        let requested = bases ?? APIPreset.allCases.map { $0.rawValue }
        var ordered: [String] = []
        if requested.contains(selected) { ordered.append(selected) }
        for base in requested where !ordered.contains(base) {
            ordered.append(base)
        }
        if ordered.isEmpty { ordered = [selected] }

        var resultsByBase: [String: [VideoItem]] = [:]
        await withTaskGroup(of: (String, [VideoItem]).self) { group in
            for base in ordered {
                group.addTask {
                    let items = await searchOne(keyword: trimmed, base: base)
                    return (base, items)
                }
            }
            for await pair in group {
                resultsByBase[pair.0] = pair.1
            }
        }

        var collected: [VideoItem] = []
        var seenNames = Set<String>()
        for base in ordered {
            for item in resultsByBase[base] ?? [] {
                let key = item.name.lowercased()
                if seenNames.contains(key) { continue }
                seenNames.insert(key)
                var copy = item
                copy.sourceBase = base
                collected.append(copy)
                if collected.count >= 80 { break }
            }
            if collected.count >= 80 { break }
        }

        return ListResult(items: collected, page: 1, pageCount: 1)
    }

    /// 单条线路搜索：先走 wd 精准搜索，若该线路忽略 wd（返回最新列表）则多页本地过滤
    private static func searchOne(keyword: String, base: String) async -> [VideoItem] {
        let encoded = keyword.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? keyword

        if let first = try? await requestList(query: "ac=videolist&wd=\(encoded)&pg=1", base: base) {
            let matched = first.items.filter { matches($0, keyword: keyword) }
            if !matched.isEmpty { return matched }

            var local: [VideoItem] = []
            for page in 2...4 {
                if let pageResult = try? await requestList(query: "ac=videolist&pg=\(page)", base: base) {
                    local.append(contentsOf: pageResult.items.filter { matches($0, keyword: keyword) })
                }
            }
            return local
        }

        return []
    }

    private static func matches(_ item: VideoItem, keyword: String) -> Bool {
        item.name.localizedCaseInsensitiveContains(keyword)
            || item.actor.localizedCaseInsensitiveContains(keyword)
            || item.typeName.localizedCaseInsensitiveContains(keyword)
    }

    static func detail(id: Int, base: String? = nil) async throws -> VideoItem? {
        let result = try await requestList(query: "ac=videolist&ids=\(id)", base: base)
        return result.items.first
    }

    // MARK: - 网络请求

    private static func requestList(query: String, base: String? = nil) async throws -> ListResult {
        let target = base ?? baseURL
        guard let url = URL(string: target + "?" + query) else {
            throw VideoAPIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        request.setValue(
            "Mozilla/5.0 (iPhone; CPU iPhone OS 15_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/15.0 Mobile/15E148 Safari/604.1",
            forHTTPHeaderField: "User-Agent"
        )

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw VideoAPIError.badResponse
        }
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw VideoAPIError.badResponse
        }

        let rawList = json["list"] as? [[String: Any]] ?? []
        let items = rawList.compactMap { parseItem($0) }
        let page = intValue(json["page"]) ?? 1
        let pageCount = max(intValue(json["pagecount"]) ?? 1, 1)
        return ListResult(items: items, page: page, pageCount: pageCount)
    }

    // MARK: - 解析

    private static func parseItem(_ dict: [String: Any]) -> VideoItem? {
        let id = intValue(dict["vod_id"]) ?? 0
        let name = stringValue(dict["vod_name"])
        guard id > 0, !name.isEmpty else { return nil }

        return VideoItem(
            id: id,
            name: name,
            pic: stringValue(dict["vod_pic"]),
            remarks: stringValue(dict["vod_remarks"]),
            typeName: stringValue(dict["type_name"]),
            year: stringValue(dict["vod_year"]),
            area: stringValue(dict["vod_area"]),
            lang: stringValue(dict["vod_lang"]),
            score: stringValue(dict["vod_score"]),
            actor: stringValue(dict["vod_actor"]),
            director: stringValue(dict["vod_director"]),
            content: cleanHTML(stringValue(dict["vod_content"])),
            playGroups: parsePlayGroups(
                from: stringValue(dict["vod_play_from"]),
                urlText: stringValue(dict["vod_play_url"])
            )
        )
    }

    private static func parsePlayGroups(from: String, urlText: String) -> [PlayGroup] {
        let froms = from.components(separatedBy: "$$$")
        let rawGroups = urlText.components(separatedBy: "$$$")
        var groups: [PlayGroup] = []

        for (index, groupText) in rawGroups.enumerated() {
            let name: String
            if index < froms.count, !froms[index].isEmpty {
                name = froms[index]
            } else {
                name = "线路\(index + 1)"
            }

            var episodes: [Episode] = []
            for part in groupText.components(separatedBy: "#") {
                let pieces = part.components(separatedBy: "$")
                guard pieces.count >= 2 else { continue }
                let epName = pieces[0].trimmingCharacters(in: .whitespacesAndNewlines)
                let epURL = pieces.dropFirst().joined(separator: "$").trimmingCharacters(in: .whitespacesAndNewlines)
                guard epURL.lowercased().hasPrefix("http") else { continue }
                episodes.append(
                    Episode(
                        name: epName.isEmpty ? "第\(episodes.count + 1)集" : epName,
                        url: epURL
                    )
                )
            }

            if !episodes.isEmpty {
                groups.append(PlayGroup(name: name, episodes: episodes))
            }
        }

        return groups
    }

    private static func intValue(_ value: Any?) -> Int? {
        if let number = value as? Int { return number }
        if let number = value as? NSNumber { return number.intValue }
        if let text = value as? String { return Int(text) }
        return nil
    }

    private static func stringValue(_ value: Any?) -> String {
        if let text = value as? String { return text }
        if let number = value as? NSNumber { return number.stringValue }
        return ""
    }

    private static func cleanHTML(_ text: String) -> String {
        var result = text
        result = result.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
        result = result.replacingOccurrences(of: "&nbsp;", with: " ")
        result = result.replacingOccurrences(of: "&amp;", with: "&")
        result = result.replacingOccurrences(of: "&quot;", with: "\"")
        result = result.replacingOccurrences(of: "&#39;", with: "'")
        result = result.replacingOccurrences(of: "&lt;", with: "<")
        result = result.replacingOccurrences(of: "&gt;", with: ">")
        result = result.replacingOccurrences(of: "&ldquo;", with: "“")
        result = result.replacingOccurrences(of: "&rdquo;", with: "”")
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
