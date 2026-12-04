import SwiftUI

/// Бейдж статуса/счётчика: одна строка, компактная плашка без стекла.
/// Цветовое кодирование всегда дублируется текстом/иконкой (не только цветом).
public struct GlassBadge: View {
    public var label: String
    public var icon: String?
    public var color: Color

    public init(label: String, icon: String? = nil, color: Color) {
        self.label = label
        self.icon = icon
        self.color = color
    }

    public var body: some View {
        HStack(spacing: 4) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .bold))
            }
            Text(label)
                .font(.system(size: 12, weight: .semibold))
                .lineLimit(1)
        }
        .foregroundStyle(color)
        .fixedSize(horizontal: true, vertical: false)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: Radius.chip, style: .continuous)
                .fill(color.opacity(0.14))
        )
    }
}
