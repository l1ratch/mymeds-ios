import SwiftUI

/// Кольцо прогресса: тонкий трек, акцентная дуга, крупное число с подписью.
/// Текст — семантические `.primary`/`.secondary`, поэтому кольцо читается и в
/// светлой, и в тёмной теме.
public struct GlassProgressRing: View {
    public var progress: Double   // 0.0 ... 1.0
    public var size: CGFloat
    public var strokeWidth: CGFloat
    public var accentColors: [Color]
    public var caption: String

    public init(
        progress: Double,
        size: CGFloat = 84,
        strokeWidth: CGFloat = 9,
        accentColors: [Color] = [Palette.primary, Color.blue],
        caption: String = "готовность"
    ) {
        self.progress = max(0.0, min(1.0, progress))
        self.size = size
        self.strokeWidth = strokeWidth
        self.accentColors = accentColors
        self.caption = caption
    }

    public var body: some View {
        let colors = accentColors.isEmpty ? [Palette.primary] : accentColors + [accentColors[0]]
        ZStack {
            Circle()
                .stroke(Color.primary.opacity(0.10),
                        style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round))

            Circle()
                .trim(from: 0, to: max(0.002, progress))
                .stroke(
                    AngularGradient(colors: colors, center: .center, angle: .degrees(-90)),
                    style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(Motion.progress, value: progress)

            VStack(spacing: 1) {
                Text("\(Int((progress * 100).rounded()))%")
                    .font(.system(size: size * 0.27, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
                Text(caption)
                    .font(.system(size: max(9, size * 0.105), weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(caption): \(Int((progress * 100).rounded())) процентов")
    }
}
