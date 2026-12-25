import Foundation
import Combine

/// 直播源与频道管理：内置源 + 自定义源 + 频道缓存
@MainActor
final class SourceManager: ObservableObject {
    @Published var sources: [Source] = []
    @Published var channelsBySource: [String: [Channel]] = [:]
    @Published var loadingSourceIDs: Set<String> = []
    @Published var errors: [String: String] = [:]

    private let customSourcesKey = "ddv.customSources.v1"
    private let channelCacheKey = "ddv.channelCache.v1"

    init() {
        loadSources()
    }

    func channels(for source: Source) -> [Channel] {
        channelsBySource[source.id] ?? []
    }

    func addCustomSource(name: String, url: String) {
        let source = Source(name: name, url: url, category: "自定义", note: "", isBuiltin: false)
        sources.append(source)
        saveCustomSources()
    }

    func removeSource(_ source: Source) {
        guard !source.isBuiltin else { return }
        sources.removeAll { $0.id == source.id }
        channelsBySource[source.id] = nil
        saveCustomSources()
        saveChannelCache()
    }

    func loadChannels(for source: Source, force: Bool = false) async {
        if !force, let cached = channelsBySource[source.id], !cached.isEmpty { return }
        if loadingSourceIDs.contains(source.id) { return }

        loadingSourceIDs.insert(source.id)
        errors[source.id] = nil
        defer { loadingSourceIDs.remove(source.id) }

        guard let url = URL(string: source.url) else {
            errors[source.id] = "源地址无效"
            return
        }

        do {
            let text = try await Self.fetchText(url: url)
            let parsed = PlaylistParser.parse(text, source: source)
            if parsed.isEmpty {
                errors[source.id] = "没有解析到频道，请检查源地址是否正确"
            } else {
                channelsBySource[source.id] = parsed
                errors[source.id] = nil
                saveChannelCache()
            }
        } catch {
            errors[source.id] = "加载失败：\(error.localizedDescription)"
        }
    }

    func clearChannelCache() {
        channelsBySource = [:]
        UserDefaults.standard.removeObject(forKey: channelCacheKey)
    }

    // MARK: - 持久化

    private func loadSources() {
        sources = Self.loadBuiltinSources() + loadCustomSources()
        channelsBySource = loadChannelCache()
    }

    private static func loadBuiltinSources() -> [Source] {
        guard let url = Bundle.main.url(forResource: "sources", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let list = try? JSONDecoder().decode([Source].self, from: data) else {
            return []
        }
        return list.map { source in
            var copy = source
            copy.isBuiltin = true
            return copy
        }
    }

    private func loadCustomSources() -> [Source] {
        guard let data = UserDefaults.standard.data(forKey: customSourcesKey),
              let list = try? JSONDecoder().decode([Source].self, from: data) else {
            return []
        }
        return list
    }

    private func saveCustomSources() {
        let custom = sources.filter { !$0.isBuiltin }
        if let data = try? JSONEncoder().encode(custom) {
            UserDefaults.standard.set(data, forKey: customSourcesKey)
        }
    }

    private func loadChannelCache() -> [String: [Channel]] {
        guard let data = UserDefaults.standard.data(forKey: channelCacheKey),
              let cache = try? JSONDecoder().decode([String: [Channel]].self, from: data) else {
            return [:]
        }
        return cache
    }

    private func saveChannelCache() {
        if let data = try? JSONEncoder().encode(channelsBySource) {
            UserDefaults.standard.set(data, forKey: channelCacheKey)
        }
    }

    // MARK: - 网络

    private static func fetchText(url: URL) async throws -> String {
        var request = URLRequest(url: url)
        request.timeoutInterval = 25
        request.setValue(
            "Mozilla/5.0 (iPhone; CPU iPhone OS 15_0 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/15.0 Mobile/15E148 Safari/604.1",
            forHTTPHeaderField: "User-Agent"
        )
        let (data, response) = try await URLSession.shared.data(for: request)
        if let http = response as? HTTPURLResponse, !(200...299).contains(http.statusCode) {
            throw URLError(.badServerResponse)
        }
        if let text = String(data: data, encoding: .utf8) { return text }
        if let text = String(data: data, encoding: .utf16) { return text }
        return String(decoding: data, as: UTF8.self)
    }
}
