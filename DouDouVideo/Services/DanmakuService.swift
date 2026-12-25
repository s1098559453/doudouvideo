import Foundation
import SwiftUI

/// 弹幕
struct DanmakuComment: Identifiable, Hashable {
    let id: String
    let time: Double
    let text: String
    let color: Int
}

/// 弹幕数据：B 站公开接口（搜索标题 → 取 cid → 拉弹幕 XML）
enum DanmakuService {
    static let userAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 15_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/15.0 Mobile/15E148 Safari/604.1"

    private static var cookie: String?
    private static var cache: [String: [DanmakuComment]] = [:]

    static func fetchComments(title: String, episode: String) async -> [DanmakuComment] {
        let key = title + "|" + episode
        if let cached = cache[key] { return cached }

        await ensureCookie()
        let headers = requestHeaders()

        let ep = episode.trimmingCharacters(in: .whitespacesAndNewlines)
        var keywords: [String] = []
        if !ep.isEmpty, !QualityParser.isQualityLabel(ep) {
            keywords.append("\(title) \(ep)")
        }
        keywords.append(title)

        var bvid: String?
        for keyword in keywords {
            if let found = await searchBVID(keyword: keyword, title: title, headers: headers) {
                bvid = found
                break
            }
        }

        guard let foundBVID = bvid,
              let cid = await fetchCID(bvid: foundBVID, headers: headers) else {
            cache[key] = []
            return []
        }

        let comments = await fetchDanmakuXML(cid: cid, headers: headers)
        cache[key] = comments
        return comments
    }

    // MARK: - 请求

    private static func ensureCookie() async {
        if cookie != nil { return }
        guard let url = URL(string: "https://api.bilibili.com/x/frontend/finger/spi") else { return }
        var request = URLRequest(url: url)
        request.timeoutInterval = 10
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("https://www.bilibili.com/", forHTTPHeaderField: "Referer")
        guard let (data, _) = try? await URLSession.shared.data(for: request),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let dataDict = json["data"] as? [String: Any] else { return }
        let b3 = dataDict["b_3"] as? String ?? ""
        let b4 = dataDict["b_4"] as? String ?? ""
        cookie = "buvid3=\(b3); buvid4=\(b4)"
    }

    private static func requestHeaders() -> [String: String] {
        var headers = ["User-Agent": userAgent, "Referer": "https://www.bilibili.com/"]
        if let cookie = cookie {
            headers["Cookie"] = cookie
        }
        return headers
    }

    private static func searchBVID(keyword: String, title: String, headers: [String: String]) async -> String? {
        guard let encoded = keyword.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "https://api.bilibili.com/x/web-interface/search/type?search_type=video&keyword=\(encoded)&page=1") else {
            return nil
        }
        var request = URLRequest(url: url)
        request.timeoutInterval = 12
        for (key, value) in headers { request.setValue(value, forHTTPHeaderField: key) }
        guard let (data, _) = try? await URLSession.shared.data(for: request),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let dataDict = json["data"] as? [String: Any],
              let results = dataDict["result"] as? [[String: Any]] else {
            return nil
        }

        let cleanTitle = title.replacingOccurrences(of: " ", with: "")
        var fallback: String?
        for item in results {
            let raw = item["title"] as? String ?? ""
            let cleaned = raw.replacingOccurrences(of: "<[^>]+>", with: "", options: .regularExpression)
                .replacingOccurrences(of: "&amp;", with: "&")
            let bvid = item["bvid"] as? String ?? ""
            if bvid.isEmpty { continue }
            if fallback == nil { fallback = bvid }
            let ct = cleaned.replacingOccurrences(of: " ", with: "")
            if ct.contains(cleanTitle) || cleanTitle.contains(ct) {
                return bvid
            }
        }
        return fallback
    }

    private static func fetchCID(bvid: String, headers: [String: String]) async -> Int? {
        guard let url = URL(string: "https://api.bilibili.com/x/web-interface/view?bvid=\(bvid)") else { return nil }
        var request = URLRequest(url: url)
        request.timeoutInterval = 12
        for (key, value) in headers { request.setValue(value, forHTTPHeaderField: key) }
        guard let (data, _) = try? await URLSession.shared.data(for: request),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let dataDict = json["data"] as? [String: Any] else {
            return nil
        }
        if let cid = dataDict["cid"] as? Int { return cid }
        if let number = dataDict["cid"] as? NSNumber { return number.intValue }
        if let pages = dataDict["pages"] as? [[String: Any]], let first = pages.first {
            if let cid = first["cid"] as? Int { return cid }
            if let number = first["cid"] as? NSNumber { return number.intValue }
        }
        return nil
    }

    private static func fetchDanmakuXML(cid: Int, headers: [String: String]) async -> [DanmakuComment] {
        guard let url = URL(string: "https://api.bilibili.com/x/v1/dm/list.so?oid=\(cid)") else { return [] }
        var request = URLRequest(url: url)
        request.timeoutInterval = 15
        for (key, value) in headers { request.setValue(value, forHTTPHeaderField: key) }
        guard let (data, _) = try? await URLSession.shared.data(for: request) else { return [] }
        let text = String(data: data, encoding: .utf8) ?? String(decoding: data, as: UTF8.self)
        guard let regex = try? NSRegularExpression(pattern: "<d p=\"([^\"]+)\">([^<]*)</d>") else { return [] }
        let ns = text as NSString
        var comments: [DanmakuComment] = []
        for match in regex.matches(in: text, range: NSRange(location: 0, length: ns.length)) {
            let params = ns.substring(with: match.range(at: 1))
            let body = ns.substring(with: match.range(at: 2))
                .replacingOccurrences(of: "&amp;", with: "&")
                .replacingOccurrences(of: "&lt;", with: "<")
                .replacingOccurrences(of: "&gt;", with: ">")
                .replacingOccurrences(of: "&quot;", with: "\"")
                .replacingOccurrences(of: "&#39;", with: "'")
            let parts = params.split(separator: ",")
            guard parts.count >= 3, let time = Double(parts[0]) else { continue }
            let color = Int(parts[2]) ?? 16777215
            if body.isEmpty { continue }
            comments.append(DanmakuComment(id: "\(match.range.location)", time: time, text: body, color: color))
            if comments.count >= 600 { break }
        }
        return comments.sorted { $0.time < $1.time }
    }
}

/// 弹幕层：按播放时间滚动显示
struct DanmakuOverlay: View {
    let comments: [DanmakuComment]
    let currentTime: Double
    let isPlaying: Bool
    var fontSize: CGFloat = 14
    var opacity: Double = 1.0

    @State private var active: [ActiveDanmaku] = []
    @State private var lastTime: Double = -1
    @State private var nextLane = 0

    struct ActiveDanmaku: Identifiable {
        let id = UUID()
        let text: String
        let start: Date
        let lane: Int
        let color: Color
    }

    var body: some View {
        GeometryReader { geo in
            TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: !isPlaying)) { context in
                ZStack(alignment: .topLeading) {
                    ForEach(active) { item in
                        let elapsed = context.date.timeIntervalSince(item.start)
                        let progress = CGFloat(min(max(elapsed / 8.0, 0), 1))
                        Text(item.text)
                            .font(.system(size: fontSize, weight: .medium))
                            .foregroundColor(item.color)
                            .shadow(color: .black.opacity(0.55), radius: 1)
                            .opacity(opacity)
                            .fixedSize()
                            .position(
                                x: geo.size.width + 60 - progress * (geo.size.width + 120),
                                y: 22 + CGFloat(item.lane) * 26
                            )
                    }
                }
            }
        }
        .clipped()
        .allowsHitTesting(false)
        .onChange(of: currentTime) { newTime in
            handleTime(newTime)
        }
        .onChange(of: comments.count) { _ in
            active = []
            lastTime = currentTime
        }
    }

    private func handleTime(_ newTime: Double) {
        if lastTime < 0 || newTime < lastTime - 1.0 {
            lastTime = newTime
            active = []
            return
        }
        if newTime > lastTime {
            let due = comments.filter { $0.time > lastTime && $0.time <= newTime }
            for comment in due.prefix(6) {
                let color: Color
                if comment.color == 16777215 || comment.color == 0 {
                    color = .white
                } else {
                    let r = Double((comment.color >> 16) & 0xFF) / 255.0
                    let g = Double((comment.color >> 8) & 0xFF) / 255.0
                    let b = Double(comment.color & 0xFF) / 255.0
                    color = Color(red: r, green: g, blue: b)
                }
                active.append(ActiveDanmaku(text: comment.text, start: Date(), lane: nextLane, color: color))
                nextLane = (nextLane + 1) % 6
            }
            lastTime = newTime
        }
        let now = Date()
        active.removeAll { now.timeIntervalSince($0.start) > 9.0 }
    }
}
