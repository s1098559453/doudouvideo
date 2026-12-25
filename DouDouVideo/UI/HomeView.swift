import SwiftUI

/// 首页（参考猫猫影视布局）：搜索栏 + 顶部分类 Tab + 筛选条 + 海报网格；"首页"Tab 展示推荐流
struct HomeView: View {
    @EnvironmentObject private var store: VideoStore
    @EnvironmentObject private var router: AppRouter

    @State private var categoryIndex: Int = -1   // -1 表示"首页"
    @State private var bannerIndex = 0
    private let bannerTimer = Timer.publish(every: 4, on: .main, in: .common).autoconnect()

    // 分类筛选
    @State private var subIndex = 0
    @State private var sortIndex = 0
    @State private var areaFilter = "全部"
    @State private var langFilter = "全部"
    @State private var yearFilter = "全部"

    @State private var items: [VideoItem] = []
    @State private var page = 1
    @State private var pageCount = 1
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var requestID = 0

    private let sorts = ["最新", "最热", "好评"]
    private let areas = ["全部", "大陆", "香港", "台湾", "美国", "法国", "英国", "日本", "韩国", "泰国"]
    private let langs = ["全部", "国语", "英语", "粤语", "韩语", "日语"]
    private let years = ["全部", "2026", "2025", "2024", "2023", "2022"]

    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    private var cardWidth: CGFloat {
        let width = UIScreen.main.bounds.width
        return max(90, (width - 28 - 20) / 3)
    }

    private var groups: [CategoryGroup] {
        VideoAPI.categories
    }

    private var currentGroup: CategoryGroup {
        groups[min(max(categoryIndex, 0), groups.count - 1)]
    }

    private var currentSub: CategorySub {
        let subs = currentGroup.subs
        return subs[min(subIndex, subs.count - 1)]
    }

    private var displayItems: [VideoItem] {
        var list = items
        if areaFilter != "全部" {
            list = list.filter { $0.area.contains(areaFilter) }
        }
        if langFilter != "全部" {
            list = list.filter { ($0.lang ?? "").contains(langFilter) }
        }
        if yearFilter != "全部" {
            list = list.filter { $0.year == yearFilter }
        }
        if sortIndex > 0 {
            list = list.sorted { (Double($0.score) ?? 0) > (Double($1.score) ?? 0) }
        }
        return list
    }

    var body: some View {
        ZStack {
            DDVTheme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                topBar
                categoryTabs

                if categoryIndex < 0 {
                    homeFeed
                } else {
                    filtersView
                    categoryGrid
                }
            }
        }
        .onAppear {
            Task { await store.loadHome() }
        }
        .onReceive(bannerTimer) { _ in
            guard store.featured.count > 1 else { return }
            withAnimation(.easeInOut(duration: 0.35)) {
                bannerIndex = (bannerIndex + 1) % store.featured.count
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .ddvSourceChanged)) { _ in
            Task { await store.loadHome(force: true) }
            if categoryIndex >= 0 {
                Task { await reload() }
            }
        }
    }

    // MARK: - 顶部搜索栏

    private var topBar: some View {
        HStack(spacing: 10) {
            Button {
                router.openSearch()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(DDVTheme.textSecondary)
                    Text("请输入关键字")
                        .foregroundColor(DDVTheme.textSecondary)
                    Spacer()
                }
                .font(.system(size: 14))
                .padding(.horizontal, 12)
                .frame(height: 38)
                .background(DDVTheme.surface)
                .cornerRadius(19)
            }
            .buttonStyle(PlainButtonStyle())

            Button {
                router.tab = 2
            } label: {
                Image(systemName: "arrow.down.circle")
                    .font(.system(size: 22))
                    .foregroundColor(DDVTheme.textPrimary)
            }
            .buttonStyle(PlainButtonStyle())

            Button {
                router.tab = 2
            } label: {
                Image(systemName: "clock")
                    .font(.system(size: 21))
                    .foregroundColor(DDVTheme.textPrimary)
            }
            .buttonStyle(PlainButtonStyle())
        }
        .padding(.horizontal, 14)
        .padding(.top, 8)
        .padding(.bottom, 4)
    }

    // MARK: - 分类 Tab

    private var categoryTabs: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 20) {
                categoryTab(title: "首页", index: -1)
                ForEach(groups.indices, id: \.self) { index in
                    categoryTab(title: groups[index].title, index: index)
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
        }
    }

    private func categoryTab(title: String, index: Int) -> some View {
        Button {
            guard index != categoryIndex else { return }
            categoryIndex = index
            if index >= 0 {
                subIndex = 0
                sortIndex = 0
                areaFilter = "全部"
                langFilter = "全部"
                yearFilter = "全部"
                Task { await reload() }
            }
        } label: {
            VStack(spacing: 4) {
                Text(title)
                    .font(.system(size: categoryIndex == index ? 19 : 16, weight: categoryIndex == index ? .bold : .regular))
                    .foregroundColor(categoryIndex == index ? DDVTheme.textPrimary : DDVTheme.textSecondary)
                Capsule()
                    .fill(categoryIndex == index ? DDVTheme.accent : Color.clear)
                    .frame(width: 18, height: 3)
            }
        }
        .buttonStyle(PlainButtonStyle())
    }

    // MARK: - 筛选条

    private var filtersView: some View {
        let subs = currentGroup.subs
        return VStack(alignment: .leading, spacing: 2) {
            filterRow(options: sorts, selected: sorts[min(sortIndex, sorts.count - 1)]) { idx in
                sortIndex = idx
            }
            filterRow(options: ["全部"] + subs.map { $0.name }, selected: subIndex == 0 ? "全部" : subs[min(subIndex, subs.count - 1)].name) { idx in
                let target = max(idx - 1, 0)
                guard target != subIndex else { return }
                subIndex = target
                Task { await reload() }
            }
            filterRow(options: areas, selected: areaFilter) { idx in
                areaFilter = areas[idx]
            }
            filterRow(options: langs, selected: langFilter) { idx in
                langFilter = langs[idx]
            }
            filterRow(options: years, selected: yearFilter) { idx in
                yearFilter = years[idx]
            }
        }
        .padding(.vertical, 2)
    }

    private func filterRow(options: [String], selected: String, onSelect: @escaping (Int) -> Void) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(options.indices, id: \.self) { idx in
                    let isSel = options[idx] == selected
                    Button {
                        onSelect(idx)
                    } label: {
                        Text(options[idx])
                            .font(.system(size: 13, weight: isSel ? .semibold : .regular))
                            .foregroundColor(isSel ? DDVTheme.accent : DDVTheme.textPrimary)
                            .padding(.horizontal, 12)
                            .frame(height: 30)
                            .background(isSel ? DDVTheme.chipSelectedBackground : DDVTheme.background)
                            .cornerRadius(15)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 3)
        }
    }

    // MARK: - 分类网格

    @ViewBuilder
    private var categoryGrid: some View {
        if isLoading && items.isEmpty {
            LoadingView(text: "正在加载 \(currentSub.name)…")
        } else if let message = errorMessage, items.isEmpty {
            ErrorView(message: message) {
                Task { await reload() }
            }
        } else {
            ScrollView(showsIndicators: false) {
                if displayItems.isEmpty {
                    Text("当前筛选条件下没有内容")
                        .font(.system(size: 13))
                        .foregroundColor(DDVTheme.textSecondary)
                        .padding(.top, 60)
                } else {
                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(displayItems) { item in
                            Button {
                                router.openDetail(item)
                            } label: {
                                PosterCard(video: item, width: cardWidth)
                            }
                            .buttonStyle(PlainButtonStyle())
                            .onAppear {
                                if item.id == displayItems.last?.id {
                                    Task { await loadMore() }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.top, 4)
                }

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
                }

                Color.clear.frame(height: 90)
            }
            .refreshable {
                await reload()
            }
        }
    }

    // MARK: - 首页推荐流

    private var homeFeed: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 16) {
                if store.isLoading && store.latest.isEmpty {
                    LoadingView(text: "正在加载精彩内容…")
                } else if let message = store.errorMessage, store.latest.isEmpty {
                    ErrorView(message: message) {
                        Task { await store.loadHome(force: true) }
                    }
                } else {
                    banner
                    hotSection
                    latestSection
                    recommendSection
                }
            }
            .padding(.top, 4)
            .padding(.bottom, 90)
        }
        .refreshable {
            await store.loadHome(force: true)
        }
    }

    @ViewBuilder
    private var banner: some View {
        if !store.featured.isEmpty {
            TabView(selection: $bannerIndex) {
                ForEach(store.featured.indices, id: \.self) { index in
                    Button {
                        router.openDetail(store.featured[index])
                    } label: {
                        bannerCard(store.featured[index])
                    }
                    .buttonStyle(PlainButtonStyle())
                    .tag(index)
                }
            }
            .tabViewStyle(PageTabViewStyle(indexDisplayMode: .never))
            .frame(height: 186)
            .padding(.horizontal, 14)
            .overlay(
                HStack(spacing: 5) {
                    ForEach(store.featured.indices, id: \.self) { index in
                        Capsule()
                            .fill(index == bannerIndex ? Color.white : Color.white.opacity(0.4))
                            .frame(width: index == bannerIndex ? 14 : 5, height: 5)
                    }
                }
                .padding(.bottom, 10),
                alignment: .bottom
            )
        }
    }

    private func bannerCard(_ item: VideoItem) -> some View {
        ZStack {
            PosterImage(urlString: item.pic)
                .frame(maxWidth: .infinity)
                .frame(height: 186)
                .blur(radius: 26)
                .scaleEffect(1.25)
                .opacity(0.75)

            Color.black.opacity(0.35)

            HStack(spacing: 14) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 6) {
                        Text("免费")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(DDVTheme.accent)
                            .clipShape(Capsule())
                        if !item.remarks.isEmpty {
                            Text(item.remarks)
                                .font(.system(size: 11))
                                .foregroundColor(.white.opacity(0.85))
                                .lineLimit(1)
                        }
                    }

                    Text(item.name)
                        .font(.system(size: 20, weight: .heavy))
                        .foregroundColor(.white)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    if !item.metaText.isEmpty {
                        Text(item.metaText)
                            .font(.system(size: 12))
                            .foregroundColor(.white.opacity(0.8))
                            .lineLimit(1)
                    }

                    HStack(spacing: 5) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 10))
                        Text("立即观看")
                            .font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(DDVTheme.accent)
                    .clipShape(Capsule())
                    .padding(.top, 2)
                }

                Spacer(minLength: 8)

                PosterImage(urlString: item.pic)
                    .frame(width: 96, height: 132)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .shadow(color: Color.black.opacity(0.45), radius: 10, x: 0, y: 6)
            }
            .padding(.horizontal, 16)
        }
        .frame(height: 186)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    @ViewBuilder
    private var hotSection: some View {
        if !store.hot.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "热播榜", subtitle: "大家都在看")
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(store.hot.prefix(10).indices, id: \.self) { index in
                            Button {
                                router.openDetail(store.hot[index])
                            } label: {
                                PosterCard(video: store.hot[index], width: 104, rank: index + 1)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding(.horizontal, 14)
                }
            }
        }
    }

    @ViewBuilder
    private var latestSection: some View {
        if !store.latest.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "最新更新", subtitle: "每日更新")
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(store.latest.prefix(12)) { item in
                        Button {
                            router.openDetail(item)
                        } label: {
                            PosterCard(video: item, width: cardWidth)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                .padding(.horizontal, 14)
            }
        }
    }

    @ViewBuilder
    private var recommendSection: some View {
        if !store.recommended.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                SectionHeader(title: "为你推荐", subtitle: "猜你喜欢")
                LazyVGrid(columns: columns, spacing: 14) {
                    ForEach(store.recommended.prefix(12)) { item in
                        Button {
                            router.openDetail(item)
                        } label: {
                            PosterCard(video: item, width: cardWidth)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                .padding(.horizontal, 14)
            }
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
