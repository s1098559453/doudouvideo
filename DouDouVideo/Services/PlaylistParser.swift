import Foundation

/// 解析 M3U / M3U8 播放列表
enum PlaylistParser {
    static func parse(_ text: String, source: Source) -> [Channel] {
        var channels: [Channel] = []
        var pendingName: String?
        var pendingGroup = "未分组"
        var pendingLogo = ""
        var seenURLs = Set<String>()

        for rawLine in text.split(whereSeparator: \.isNewline) {
            let line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
            if line.isEmpty { continue }

            if line.hasPrefix("#EXTINF") {
                let attrs = parseAttributes(line)
                var name = attrs["tvg-name"] ?? ""
                if let comma = line.range(of: ",", options: .backwards) {
                    let tail = String(line[comma.upperBound...]).trimmingCharacters(in: .whitespaces)
                    if !tail.isEmpty { name = tail }
                }
                if name.isEmpty { name = "未命名频道" }
                pendingName = name
                pendingGroup = attrs["group-title"] ?? "未分组"
                pendingLogo = attrs["tvg-logo"] ?? ""
                continue
            }

            if line.hasPrefix("#") { continue }

            guard let name = pendingName,
                  let url = URL(string: line),
                  let scheme = url.scheme?.lowercased(),
                  scheme == "http" || scheme == "https" || scheme == "rtmp" || scheme == "rtsp" else {
                continue
            }

            if seenURLs.contains(line) { continue }
            seenURLs.insert(line)

            channels.append(
                Channel(
                    name: name,
                    url: line,
                    group: pendingGroup,
                    logo: pendingLogo,
                    sourceID: source.id,
                    sourceName: source.name
                )
            )
            pendingName = nil
            pendingGroup = "未分组"
            pendingLogo = ""
        }

        return channels
    }

    private static func parseAttributes(_ line: String) -> [String: String] {
        var result: [String: String] = [:]
        guard let regex = try? NSRegularExpression(pattern: "([A-Za-z0-9\\-]+)=\"([^\"]*)\"") else {
            return result
        }
        let ns = line as NSString
        let matches = regex.matches(in: line, range: NSRange(location: 0, length: ns.length))
        for match in matches where match.numberOfRanges == 3 {
            let key = ns.substring(with: match.range(at: 1))
            let value = ns.substring(with: match.range(at: 2))
            result[key] = value
        }
        return result
    }
}
