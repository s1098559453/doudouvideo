import SwiftUI
import Combine

/// 频道页：分类 + 子分类 + 分类内搜索 + 海报网格 + 上拉加载更多
struct ChannelView: View {
    @EnvironmentObject private var router: AppRouter

    @State private var groupIndex: Int
    @State private var subIndex = 0

    @State private var items: [VideoItem] = []
    @State private var page = 1
    @State private var pageCount = 1
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var started = false
    @State private var requestID = 0

    @State private var query = ""
    @State private var searchResults: [VideoItem] = []
    @State private var isSearching = false
    @State private var searched = false

    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    init(initialGroupIndex: Int = 0) {
        let count = max(VideoAPI.categories.count, 1)
        let safe = min(max(initialGroupIndex, 0), count - 1)
        _groupIndex = State(initialValue: safe)
    }

    private var cardWidth: CGFloat {
        let width = UIScreen.main.bounds.width
        return max(90, (width - 32 - 20) / 3)
    }

    private var groups: [CategoryGroup] {
        VideoAPI.categories
    }

    private var currentGroup: CategoryGroup {
        groups[min(groupIndex, groups.count - 1)]
    }

    private var currentSub: CategorySub {
        let subs = currentGroup.subs
        return subs[min(subIndex, subs.count - 1)]
    }

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        ZStack {
            DDVTheme.background.ignoresSafeArea()
            VStack(spacing: 0) {
                topTabs
                subTabs
                searchBar
                content
            }
        }
        .onAppear {
            if !started {
                started = true
                applyPendingGroup(reloadAfter: false)
                Task { await reload() }
            } else {
                applyPendingGroup(reloadAfter: true)
            }
        }
        .onChange(of: router.channelGroup) { _ in
            applyPendingGroup(reloadAfter: true)
        }
        .onReceive(NotificationCenter.default.publisher(for: .ddvSourceChanged)) { _ in
            subIndex = 0
            clearSearch()
            Task { await reload() }
        }
    }

    // MARK: - 顶部分类

    private var topTabs: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 22) {
                ForEach(groups.indices, id: \.self) { index in
                    Button {
                        guard index != groupIndex else { return }
                        groupIndex = index
                        subIndex = 0
                        clearSearch()
                        Task { await reload() }
                    } label: {
                        VStack(spacing: 5) {
                            Text(groups[index].title)
                                .font(.system(size: index == groupIndex ? 18 : 15, weight: index == groupIndex ? .bold : .medium))
                                .foregroundColor(index == groupIndex ? .white : DDVTheme.textSecondary)
                            Capsule()
                                .fill(index == groupIndex ? DDVTheme.accent : Color.clear)
                                .frame(width: 20, height: 3)
                        }
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
        }
    }

    private var subTabs: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(currentGroup.subs.indices, id: \.self) { index in
                    Button {
                        guard index != subIndex else { return }
                        subIndex = index
                        clearSearch()
                        Task { await reload() }
                    } label: {
                        Text(currentGroup.subs[index].name)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(index == subIndex ? .white : DDVTheme.textSecondary)
                            .padding(.horizontal, 12)
                            .frame(height: 30)
                            .background(index == subIndex ? DDVTheme.accent : DDVTheme.surface)
                            .cornerRadius(15)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
        }
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Button {
                Task { await runSearch() }
            } label: {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(DDVTheme.textSecondary)
            }
            .buttonStyle(PlainButtonStyle())

            TextField("", text: $query)
                .placeholder(when: query.isEmpty) {
                    Text("在「\(currentGroup.title)」中搜索")
                        .foregroundColor(DDVTheme.textSecondary)
                }
                .foregroundColor(.white)
                .autocapitalization(.none)
                .disableAutocorrection(true)
                .submitLabel(.search)
                .onSubmit {
                    Task { await runSearch() }
                }

            if !query.isEmpty {
                Button {
                    clearSearch()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(DDVTheme.textSecondary)
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .font(.system(size: 13))
        .padding(.horizontal, 12)
        .frame(height: 36)
        .background(DDVTheme.surface)
        .cornerRadius(18)
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
    }

    // MARK: - 内容

    @ViewBuilder
    private var content: some View {
        if searched && !trimmedQuery.isEmpty {
            searchContent
        } else if isLoading && items.isEmpty {
            LoadingView(text: "正在加载 \(currentSub.name)…")
        } else if let message = errorMessage, items.isEmpty {
            ErrorView(message: message) {
                Task { await reload() }
            }
        } else {
            ScrollView(showsIndicators: false) {
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(items) { item in
                        Button {
                            router.openDetail(item)
                        } label: {
                            PosterCard(video: item, width: cardWidth)
                        }
                        .buttonStyle(PlainButtonStyle())
                        .onAppear {
                            if item.id == items.last?.id {
                                Task { await loadMore() }
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)

                if isLoading && !items.isEmpty {
                    HStack(spacing: 8) {
                        ProgressView()
                            .progressViewStyle(.circular)
                            .scaleEffect(0.7)
                        Text("加载更多…")
                            .font(.system(size: 12))
                            .foregroundColor(DDVTheme.textSecondary)
                    }
                    .padding(.vertical, 18)
                } else if page >= pageCount && !items.isEmpty {
                    Text("没有更多了")
                        .font(.system(size: 12))
                        .foregroundColor(DDVTheme.textSecondary)
                        .padding(.vertical, 18)
                }

                Color.clear
                    .frame(height: 96)
            }
            .refreshable {
                await reload()
            }
        }
    }

    @ViewBuilder
    private var searchContent: some View {
        if isSearching {
            LoadingView(text: "正在搜索…")
        } else {
            let scoped = scopedResults(searchResults)
            if scoped.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 34))
                        .foregroundColor(DDVTheme.textSecondary)
                    Text("「\(currentGroup.title)」下没有找到相关影视")
                        .font(.system(size: 14))
                        .foregroundColor(DDVTheme.textSecondary)
                    Text("当前只显示该分类内的搜索结果")
                        .font(.system(size: 11))
                        .foregroundColor(DDVTheme.textSecondary.opacity(0.8))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView(showsIndicators: false) {
                    Text("「\(currentGroup.title)」相关 · 共 \(scoped.count) 个")
                        .font(.system(size: 11))
                        .foregroundColor(DDVTheme.textSecondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 6)

                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(scoped) { item in
                            Button {
                                router.openDetail(item)
                            } label: {
                                PosterCard(video: item, width: cardWidth)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 96)
                }
            }
        }
    }

    // MARK: - 搜索

    private func clearSearch() {
        query = ""
        searched = false
        searchResults = []
    }

    private func applyPendingGroup(reloadAfter: Bool) {
        guard let target = router.channelGroup else { return }
        router.channelGroup = nil
        guard target >= 0, target < groups.count, target != groupIndex else { return }
        groupIndex = target
        subIndex = 0
        clearSearch()
        if reloadAfter {
            Task { await reload() }
        }
    }

    private func scopedResults(_ results: [VideoItem]) -> [VideoItem] {
        let subNames = currentGroup.subs.map { $0.name }
        return results.filter { item in
            guard !item.typeName.isEmpty else { return false }
            return subNames.contains { name in
                item.typeName.contains(name) || name.contains(item.typeName)
            }
        }
    }

    @MainActor
    private func runSearch() async {
        guard !trimmedQuery.isEmpty else {
            searched = false
            searchResults = []
            return
        }
        isSearching = true
        searched = true
        defer { isSearching = false }
        if let result = try? await VideoAPI.search(keyword: trimmedQuery, bases: [VideoAPI.baseURL]) {
            searchResults = result.items
        } else {
            searchResults = []
        }
    }

    // MARK: - 数据

    @MainActor
    private func reload() async {
        requestID += 1
        let myID = requestID
        isLoading = true
        errorMessage = nil
        items = []
        page = 1
        pageCount = 1

        let sub = currentSub
        do {
            let result = try await VideoAPI.list(type: sub.type, page: 1)
            guard myID == requestID else { return }
            items = result.items
            page = result.page
            pageCount = result.pageCount
            if items.isEmpty {
                errorMessage = "这个分类暂时没有内容"
            }
        } catch {
            guard myID == requestID else { return }
            errorMessage = "加载失败：\(error.localizedDescription)"
        }
        if myID == requestID {
            isLoading = false
        }
    }

    @MainActor
    private func loadMore() async {
        guard !isLoading, page < pageCount else { return }
        let myID = requestID
        isLoading = true
        let nextPage = page + 1
        let sub = currentSub

        do {
            let result = try await VideoAPI.list(type: sub.type, page: nextPage)
            guard myID == requestID else { return }
            let existing = Set(items.map { $0.id })
            items.append(contentsOf: result.items.filter { !existing.contains($0.id) })
            page = result.page
            pageCount = result.pageCount
        } catch {
            // 加载更多失败时保持当前列表
        }
        if myID == requestID {
            isLoading = false
        }
    }
}

extension Notification.Name {
    static let ddvSourceChanged = Notification.Name("ddv.source.changed")
}
