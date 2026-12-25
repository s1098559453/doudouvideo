import SwiftUI

/// 豆豆视频配色（浅色主题，参考猫猫影视风格：白底 + 蓝色强调）
enum DDVTheme {
    static let background = Color(red: 1.0, green: 1.0, blue: 1.0)
    static let surface = Color(red: 0.95, green: 0.96, blue: 0.97)
    static let surfaceLight = Color(red: 0.90, green: 0.91, blue: 0.93)
    static let accent = Color(red: 0.16, green: 0.47, blue: 0.96)
    static let accentPink = Color(red: 0.98, green: 0.35, blue: 0.32)
    static let textPrimary = Color(red: 0.09, green: 0.09, blue: 0.11)
    static let textSecondary = Color(red: 0.52, green: 0.52, blue: 0.56)
    static let chipSelectedBackground = Color(red: 0.86, green: 0.92, blue: 1.0)
    static let cardGradient = LinearGradient(
        colors: [DDVTheme.accent, Color(red: 0.36, green: 0.64, blue: 1.0)],
        startPoint: .leading,
        endPoint: .trailing
    )
}

extension View {
    /// TextField 自定义占位符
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
