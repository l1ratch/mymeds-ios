import SwiftUI

/// Поверхность поля ввода и ячеек: плоская системная плашка.
///
/// Имя `liquidGlass` сохранено ради существующих вызовов, но стекло здесь
/// больше не используется: по гайдам Liquid Glass материал — для контролов и
/// навигации, а поля и ячейки контента должны быть нейтральными поверхностями.
public struct FieldSurfaceModifier: ViewModifier {
    public var cornerRadius: CGFloat
    public var tintColor: Color?

    public init(cornerRadius: CGFloat = Radius.field, tintColor: Color? = nil) {
        self.cornerRadius = cornerRadius
        self.tintColor = tintColor
    }

    public func body(content: Content) -> some View {
        content
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(Palette.field)
                    if let tintColor {
                        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                            .fill(tintColor.opacity(0.10))
                    }
                }
            }
    }
}

public extension View {
    func liquidGlass(cornerRadius: CGFloat = Radius.field, tint: Color? = nil) -> some View {
        modifier(FieldSurfaceModifier(cornerRadius: cornerRadius, tintColor: tint))
    }
}
