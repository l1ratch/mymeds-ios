import SwiftUI
import MyMedsCore
import DesignSystem

/// Строка приёма = один Entry (§5). Один компонент на «Сегодня», траекторию и
/// лист дня (§12). Иерархия: статус-иконка → название (semibold) → доза/блок
/// (footnote, secondary); справа две кнопки отметки с тач-таргетом 44pt.
struct IntakeRow: View {
    let item: DataStore.DayItem
    var onDetail: () -> Void
    var onError: (String) -> Void

    @Environment(DataStore.self) private var store

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: statusIcon)
                .font(.system(size: 20, weight: .semibold))
                .foregroundStyle(item.status.color)
                .frame(width: 36, height: 36)
                .background(Circle().fill(item.status.color.opacity(0.12)))

            VStack(alignment: .leading, spacing: 3) {
                Text(item.medication.name)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.primary)
                Text("\(doseText(item.plannedDose, unit: item.medication.unit)) · \(item.plan.name), день \(item.entry.day)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)

            HStack(spacing: 2) {
                markButton(status: .taken, icon: "checkmark", tint: .green)
                markButton(status: .skipped, icon: "xmark", tint: .orange)
            }
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
        .onTapGesture(perform: onDetail)
        .animation(Motion.statusChange, value: item.status)
    }

    private var statusIcon: String {
        switch item.status {
        case .taken: return "checkmark.circle.fill"
        case .skipped: return "xmark.circle.fill"
        case .missed: return "exclamationmark.circle.fill"
        case .pending: return "circle.dashed"
        case .scheduled: return "circle"
        }
    }

    private func markButton(status: Intake.Status, icon: String, tint: Color) -> some View {
        let selected = item.intake?.status == status
        return Button {
            do {
                try store.mark(planId: item.entry.planId, day: item.entry.day, status: status)
                HapticManager.shared.notifySuccess()
            } catch {
                onError(error.localizedDescription)
            }
        } label: {
            Image(systemName: icon)
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(selected ? Color.white : tint)
                .frame(width: 34, height: 34)
                .background(Circle().fill(selected ? tint : tint.opacity(0.12)))
                .frame(width: 44, height: 44)     // тач-таргет ≥44pt (HIG)
                .contentShape(Circle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(status == .taken ? "Принял" : "Пропустил")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}
