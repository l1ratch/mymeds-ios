import SwiftUI

/// Единая палитра. Per-лекарство цвета берутся из `Medication.colorHex` (модель).
/// Все значения — семантические: фон, поверхности и текст следуют системной теме.
public enum Palette {
    /// Акцент приложения — только для интерактива (кнопки, выделение).
    public static let primary = Color(red: 0.0, green: 0.78, blue: 0.95)
    public static let secondary = Color(red: 0.55, green: 0.2, blue: 1.0)

    /// Фон экрана (systemGroupedBackground: светлая — #F2F2F7, тёмная — #000).
    public static let background = Color(uiColor: .systemGroupedBackground)
    /// Поверхность карточки/строки.
    public static let surface = Color(uiColor: .secondarySystemGroupedBackground)
    /// Поле ввода, вложенные блоки, вторичная поверхность.
    public static let field = Color(uiColor: .tertiarySystemGroupedBackground)
    /// Тонкая граница карточек.
    public static let border = Color.primary.opacity(0.08)
}
