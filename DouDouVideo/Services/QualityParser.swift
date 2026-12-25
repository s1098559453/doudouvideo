import Foundation

/// 画质选项
struct QualityOption: Identifiable, Hashable {
    let id: String
    let label: String
    let url: String
    let height: Int
}

/// 解析 m3u8 主播放列表中的清晰度，优先 4K / 最高画质
enum QualityParser {
    static let userAgent = "Mozilla/5.0 (iPhone; CPU iPhone OS 15_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/15.0 Mobile/15E148 Safari/604.1"

    /// 拉取剧集地址并解析可选画质；不是主列表时返回空数组
    static func fetchQualities(episodeURL: String) async -> [QualityOption] {
        guard let url = URL(string: episodeURL) else { return [] }
        var request = URLRequest(url: url)
        request.timeoutInterval = 8
        request.setValue(userAgent, forHTTPHeaderField: "User-Agent")
        guard let (data, _) = try? await URLSession.shared.data(for: request),
              let text = String(data: data, encoding: .utf8),
              text.contains("#EXT-X-STREAM-INF") else {
            return []
        }
        return parseMaster(text, baseURL: url)
    }

    static func parseMaster(_ text: String, baseURL: URL) -> [QualityOption] {
        let lines = text.split(whereSeparator: \.isNewline).map { String($0).trimmingCharacters(in: .whitespaces) }
        var options: [QualityOption] = []
        var index = 0

        while index < lines.count {
            let line = lines[index]
            if line.hasPrefix("#EXT-X-STREAM-INF") {
                let height = resolutionHeight(in: line)
                var next = index + 1
                while next < lines.count && (lines[next].isEmpty || lines[next].hasPrefix("#")) {
                    next += 1
                }
                if next < lines.count,
                   let resolved = URL(string: lines[next], relativeTo: baseURL)?.absoluteURL {
                    let urlString = resolved.absoluteString
                    options.append(
                        QualityOption(
                            id: "\(height)|\(urlString)",
                            label: qualityLabel(height: height),
                            url: urlString,
                            height: height
                        )
                    )
                    index = next
                }
            }
            index += 1
        }

        var seenHeights = Set<Int>()
        var unique: [QualityOption] = []
        for option in options.sorted(by: { $0.height > $1.height }) where !seenHeights.contains(option.height) {
            seenHeights.insert(option.height)
            unique.append(option)
        }
        return unique
    }

    static func resolutionHeight(in line: String) -> Int {
        guard let range = line.range(of: "RESOLUTION=") else { return 0 }
        let rest = line[range.upperBound...]
        let token = rest.split(separator: ",").first.map { String($0) } ?? String(rest)
        let parts = token.trimmingCharacters(in: .whitespaces).lowercased().split(separator: "x")
        if parts.count == 2, let height = Int(parts[1]) {
            return height
        }
        return 0
    }

    static func qualityLabel(height: Int) -> String {
        switch height {
        case 2160...: return "4K"
        case 1440..<2160: return "2K"
        case 1080..<1440: return "1080P"
        case 720..<1080: return "720P"
        case 480..<720: return "480P"
        case 360..<480: return "360P"
        default: return "标清"
        }
    }

    /// 剧集名称是否为画质标签（4K / HD / 蓝光 等）
    static func isQualityLabel(_ name: String) -> Bool {
        let upper = name.uppercased()
        let keys = ["4K", "2K", "8K", "1080", "720", "480", "HD", "SD", "超清", "高清", "标清", "蓝光", "原画", "极速"]
        return keys.contains { upper.contains($0) }
    }
}
