import SwiftUI

/// 搜索页：搜索框、历史记录、热门推荐、结果网格
struct SearchView: View {
    @EnvironmentObject private var favorites: FavoritesStore
    @EnvironmentObject private var history: HistoryStore
    @Environment(\.dismiss) private var dismiss

    @State private var query = ""
    @State private var results: [VideoItem] = []
    @State private var isSearching = false
    @State private var searched = false
    @State private var errorMessage: String?
    @State private var keywords: [String] = []
    @State private var selectedDetail: VideoItem?
    @FocusState private var focused: Bool

    private let historyKey = "ddv.search.keywords"
    private let hotKeywords = ["庆余年", "长相思", "狂飙", "三体", "繁花", "沧元图", "斗破苍穹", "热辣滚烫", "与凤行"]

    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    private var cardWidth: CGFloat {
        let width = UIScreen.main.bounds.width
        return max(90, (width - 32 - 20) / 3)
    }

    var body: some View {
        ZStack {
            DDVTheme.background.ignoresSafeArea()

            VStack(spacing: 0) {
                searchHeader

                if !searched && results.isEmpty {
                    historyView
                } else if isSearching && results.isEmpty {
                    LoadingView(text: "正在搜索…")
                } else if let message = errorMessage, results.isEmpty {
                    ErrorView(message: message) {
                        Task { await performSearch(query) }
                    }
                } else if results.isEmpty {
                    emptyView
                } else {
                    resultsView
                }
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            loadKeywords()
            focused = true
        }
        .fullScreenCover(item: $selectedDetail) { item in
            DetailView(video: item)
                .environmentObject(favorites)
                .environmentObject(history)
        }
    }

    // MARK: - 搜索框

    private var searchHeader: some View {
        HStack(spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(DDVTheme.textSecondary)

                TextField("", text: $query)
                    .focused($focused)
                    .placeholder(when: query.isEmpty) {
                        Text("请输入关键字")
                            .foregroundColor(DDVTheme.textSecondary)
                    }
                    .foregroundColor(DDVTheme.textPrimary)
                    .autocapitalization(.none)
                    .disableAutocorrection(true)
                    .submitLabel(.search)
                    .onSubmit {
                        Task { await performSearch(query) }
                    }

                if !query.isEmpty {
                    Button {
                        query = ""
                        results = []
                        searched = false
                        errorMessage = nil
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(DDVTheme.textSecondary)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .font(.system(size: 14))
            .padding(.horizontal, 12)
            .frame(height: 40)
            .background(DDVTheme.surface)
            .cornerRadius(20)

            Button("取消") {
                dismiss()
            }
            .font(.system(size: 14, weight: .medium))
            .foregroundColor(DDVTheme.accent)
            .buttonStyle(PlainButtonStyle())
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 8)
    }

    // MARK: - 搜索历史 / 热门

    private var historyView: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 18) {
                if !keywords.isEmpty {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("搜索历史")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundColor(DDVTheme.textPrimary)
                            Spacer()
                            Button {
                                keywords = []
                                saveKeywords()
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 13))
                                    .foregroundColor(DDVTheme.textSecondary)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                        .padding(.horizontal, 16)

                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(keywords, id: \.self) { word in
                                    Button {
                                        query = word
                                        Task { await performSearch(word) }
                                    } label: {
                                        Text(word)
                                            .font(.system(size: 13))
                                            .foregroundColor(DDVTheme.textPrimary)
                                            .padding(.horizontal, 12)
                                            .frame(height: 30)
                                            .background(DDVTheme.surface)
                                            .cornerRadius(15)
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                }
                            }
                            .padding(.horizontal, 16)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("热门搜索")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(DDVTheme.textPrimary)
                        .padding(.horizontal, 16)

                    LazyVGrid(columns: columns, spacing: 10) {
                        ForEach(hotKeywords, id: \.self) { word in
                            Button {
                                query = word
                                Task { await performSearch(word) }
                            } label: {
                                Text(word)
                                    .font(.system(size: 13))
                                    .foregroundColor(DDVTheme.textPrimary)
                                    .lineLimit(1)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 34)
                                    .background(DDVTheme.surface)
                                    .cornerRadius(8)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding(.horizontal, 16)
                }
            }
            .padding(.top, 10)
        }
    }

    private var emptyView: some View {
        VStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 34))
                .foregroundColor(DDVTheme.textSecondary)
            Text("没有找到相关影视")
                .font(.system(size: 14))
                .foregroundColor(DDVTheme.textSecondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var resultsView: some View {
        ScrollView(showsIndicators: false) {
            Text("已聚合全部线路，共 \(results.count) 个结果")
                .font(.system(size: 11))
                .foregroundColor(DDVTheme.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.top, 6)

            LazyVGrid(columns: columns, spacing: 14) {
                ForEach(results) { item in
                    Button {
                        selectedDetail = item
                    } label: {
                        PosterCard(video: item, width: cardWidth)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
    }

    // MARK: - 搜索逻辑

    @MainActor
    private func performSearch(_ keyword: String) async {
        let trimmed = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        focused = false
        isSearching = true
        searched = true
        errorMessage = nil
        addKeyword(trimmed)

        do {
            let result = try await VideoAPI.search(keyword: trimmed)
            results = result.items
        } catch {
            results = []
            errorMessage = "搜索失败：\(error.localizedDescription)"
        }
        isSearching = false
    }

    private func loadKeywords() {
        keywords = UserDefaults.standard.stringArray(forKey: historyKey) ?? []
    }

    private func saveKeywords() {
        UserDefaults.standard.set(keywords, forKey: historyKey)
    }

    private func addKeyword(_ word: String) {
        keywords.removeAll { $0 == word }
        keywords.insert(word, at: 0)
        if keywords.count > 20 {
            keywords = Array(keywords.prefix(20))
        }
        saveKeywords()
    }
}
