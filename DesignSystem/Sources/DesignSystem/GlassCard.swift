import SwiftUI

/// Карточка контента: плоская системная поверхность + тонкая граница.
///
/// По гайдам Liquid Glass стекло — у контролов и навигации, **не** у контента:
/// контентные карточки в стекле дают «мыло», низкий контраст и визуальный шум.
/// Имя сохранено ради существующих вызовов; `tint` — едва заметная подсветка
/// (акцент лекарства/статуса), а не материал.
public struct GlassCard<Content: View>: View {
    public var cornerRadius: CGFloat
    public var tint: Color?
    @ViewBuilder public var content: Content

    public init(
        cornerRadius: CGFloat = Radius.card,
        tint: Color? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.cornerRadius = cornerRadius
        self.tint = tint
        self.content = content()
    }

    public var body: some View {
        content
            .padding(16)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(Palette.surface)
                    if let tint {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(tint.opacity(0.06))
                    }
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Palette.border, lineWidth: 1)
            }
    }
}
