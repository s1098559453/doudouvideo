import SwiftUI

/// 添加自定义 M3U/M3U8 源
struct AddSourceView: View {
    @EnvironmentObject private var sourceManager: SourceManager
    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var urlText = ""
    @State private var message = ""
    @State private var showAlert = false

    var body: some View {
        NavigationView {
            ZStack {
                DDVTheme.background.ignoresSafeArea()
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("添加自定义源")
                            .font(.system(size: 20, weight: .bold))
                            .foregroundColor(.white)
                        Text("支持 M3U / M3U8 直播源地址，添加后会出现在首页直播源列表中。")
                            .font(.system(size: 12))
                            .foregroundColor(DDVTheme.textSecondary)

                        field(title: "源名称", placeholder: "例如：我的直播源", text: $name, keyboard: .default)
                        field(title: "源地址", placeholder: "https://example.com/playlist.m3u", text: $urlText, keyboard: .URL)

                        Button {
                            save()
                        } label: {
                            Text("保存并添加")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 48)
                                .background(DDVTheme.accent)
                                .cornerRadius(12)
                        }
                        .buttonStyle(PlainButtonStyle())
                        .padding(.top, 6)
                    }
                    .padding(16)
                }
            }
            .navigationTitle("添加源")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        dismiss()
                    }
                }
            }
        }
        .alert(isPresented: $showAlert) {
            Alert(
                title: Text("提示"),
                message: Text(message),
                dismissButton: .default(Text("好"))
            )
        }
    }

    private func field(
        title: String,
        placeholder: String,
        text: Binding<String>,
        keyboard: UIKeyboardType
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(DDVTheme.textSecondary)
            TextField("", text: text)
                .placeholder(when: text.wrappedValue.isEmpty) {
                    Text(placeholder)
                        .foregroundColor(DDVTheme.textSecondary)
                }
                .foregroundColor(.white)
                .autocapitalization(.none)
                .disableAutocorrection(true)
                .keyboardType(keyboard)
                .padding(.horizontal, 12)
                .frame(height: 44)
                .background(DDVTheme.surface)
                .cornerRadius(10)
        }
    }

    private func save() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedURL = urlText.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !trimmedURL.isEmpty,
              let url = URL(string: trimmedURL),
              let scheme = url.scheme?.lowercased(),
              scheme == "http" || scheme == "https" else {
            message = "请输入正确的 http/https 源地址"
            showAlert = true
            return
        }

        let finalName = trimmedName.isEmpty ? (url.host ?? "自定义源") : trimmedName
        sourceManager.addCustomSource(name: finalName, url: trimmedURL)
        dismiss()
    }
}
