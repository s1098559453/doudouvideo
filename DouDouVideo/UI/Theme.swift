import SwiftUI

/// 豆豆视频配色（CatTV 风格深色 + 橙红渐变）
enum DDVTheme {
    static let background = Color(red: 0.055, green: 0.06, blue: 0.09)
    static let surface = Color(red: 0.11, green: 0.12, blue: 0.16)
    static let surfaceLight = Color(red: 0.17, green: 0.18, blue: 0.24)
    static let accent = Color(red: 1.0, green: 0.58, blue: 0.20)
    static let accentPink = Color(red: 1.0, green: 0.36, blue: 0.42)
    static let textPrimary = Color.white
    static let textSecondary = Color.white.opacity(0.55)
    static let cardGradient = LinearGradient(
        colors: [DDVTheme.accent, DDVTheme.accentPink],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

extension View {
    /// TextField 的自定义占位符
    func placeholder<Content: View>(
        when shouldShow: Bool,
        alignment: Alignment = .leading,
        @ViewBuilder placeholder: () -> Content
    ) -> some View {
        ZStack(alignment: alignment) {
            placeholder().opacity(shouldShow ? 1 : 0)
            self
        }
    }
}
