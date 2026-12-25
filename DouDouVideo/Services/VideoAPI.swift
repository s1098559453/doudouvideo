import Foundation

/// 内置免费资源线路
enum APIPreset: String, CaseIterable, Identifiable {
    case bdzy = "https://api.apibdzy.com/api.php/provide/vod/"
    case wujin = "https://api.wujinapi.me/api.php/provide/vod/"
    case zuida = "https://api.zuidapi.com/api.php/provide/vod/"

    var id: String { rawValue }

    var name: String {
        switch self {
        case .bdzy: return "暴风资源"
        case .wujin: return "无尽资源"
        case .zuida: return "最达资源"
        }
    }

    var note: String {
        switch self {
        case .bdzy: return "推荐 · 资源全 · 支持搜索"
        case .wujin: return "备用 · 线路稳定"
        case .zuida: return "备用 · 更新快"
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

    /// 聚合全部线路搜索：当前线路优先，其它线路兜底；不忽略关键词的源做本地过滤
    static func search(keyword: String, page: Int = 1) async throws -> ListResult {
        let trimmed = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return ListResult(items: [], page: 1, pageCount: 1)
        }

        let selected = baseURL
        var ordered: [String] = [selected]
        for preset in APIPreset.allCases where preset.rawValue != selected {
            ordered.append(preset.rawValue)
        }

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
