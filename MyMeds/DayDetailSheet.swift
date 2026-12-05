import SwiftUI
import MyMedsCore
import DesignSystem

/// Детали дня: статус, плановая/фактическая доза, правка дозы, отметка и сброс.
/// Нативные секции списка — как в системных приложениях.
struct DayDetailSheet: View {
    let item: DataStore.DayItem

    @Environment(DataStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var doseInput: String = ""
    @State private var errorText: String?

    private var currentIntake: Intake? {
        store.intake(planId: item.entry.planId, day: item.entry.day)
    }

    private var status: IntakeStatus {
        StatusResolver.status(intake: currentIntake, on: item.entry.on, today: .today())
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 10) {
                        Text(item.medication.name)
                            .font(.title3.weight(.bold))
                            .foregroundStyle(.primary)
                        Spacer(minLength: 8)
                        GlassBadge(label: status.label, icon: status.icon, color: status.color)
                    }
                    .padding(.vertical, 2)

                    LabeledContent("Блок") {
                        Text("\(item.plan.name) · день \(item.entry.day) из \(item.plan.durationDays)")
                            .multilineTextAlignment(.trailing)
                    }
                    if let form = item.medication.form {
                        LabeledContent("Форма", value: form)
                    }
                    if let rule = item.medication.intakeRule {
                        LabeledContent("Приём", value: rule)
                    }
                    if let takenAt = currentIntake?.takenAt {
                        LabeledContent("Отмечено") {
                            Text(takenAt, style: .time)
                        }
                    }
                }

                Section {
                    LabeledContent("По плану",
                                   value: doseText(item.entry.dose, unit: item.medication.unit))
                    if let override = currentIntake?.doseOverride {
                        LabeledContent("Своя доза",
                                       value: doseText(override, unit: item.medication.unit))
                    }
                    if let actual = currentIntake?.actualDose {
                        LabeledContent("Фактически",
                                       value: doseText(actual, unit: item.medication.unit))
                    }
                    HStack(spacing: 10) {
                        TextField("Доза", text: $doseInput)
                            .keyboardType(.decimalPad)
                            .textFieldStyle(.roundedBorder)
                        Text(item.medication.unit.title)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Button("Сохранить") { saveDose() }
                            .buttonStyle(.glass)
                            .tint(item.medication.accent)
                    }
                    Button("Вернуть плановую дозу", systemImage: "arrow.uturn.backward") {
                        doseInput = formatDose(item.entry.dose)
                        saveDose(clear: true)
                    }
                } header: {
                    Text("Доза")
                } footer: {
                    Text(status == .taken || status == .skipped
                         ? "Отметка есть — правка изменит фактическую дозу."
                         : "Отметки нет — правка изменит плановую дозу дня.")
                }

                Section {
                    Button {
                        mark(.taken)
                    } label: {
                        Label("Принял", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                    }
                    .disabled(currentIntake?.status == .taken)

                    Button {
                        mark(.skipped)
                    } label: {
                        Label("Пропустил", systemImage: "xmark.circle.fill")
                            .foregroundStyle(.orange)
                    }
                    .disabled(currentIntake?.status == .skipped)

                    if currentIntake?.status != nil {
                        Button(role: .destructive) {
                            do {
                                try store.resetMark(planId: item.entry.planId, day: item.entry.day)
                                HapticManager.shared.notifyWarning()
                            } catch {
                                errorText = error.localizedDescription
                            }
                        } label: {
                            Label("Сбросить отметку", systemImage: "arrow.counterclockwise")
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(item.entry.on.humanText)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Готово") { dismiss() }
                }
            }
            .alert("Ошибка", isPresented: Binding(get: { errorText != nil },
                                                  set: { if !$0 { errorText = nil } })) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorText ?? "")
            }
            .animation(Motion.statusChange, value: status)
        }
        .onAppear {
            doseInput = formatDose(currentIntake?.actualDose ?? item.plannedDose)
        }
    }

    private func mark(_ status: Intake.Status) {
        do {
            try store.mark(planId: item.entry.planId, day: item.entry.day, status: status)
            HapticManager.shared.notifySuccess()
        } catch {
            errorText = error.localizedDescription
        }
    }

    private func saveDose(clear: Bool = false) {
        do {
            if clear {
                try store.setDose(nil, planId: item.entry.planId, day: item.entry.day)
            } else {
                let normalized = doseInput.replacingOccurrences(of: ",", with: ".")
                guard let value = Double(normalized) else {
                    errorText = "Не число: «\(doseInput)»"
                    return
                }
                try store.setDose(value, planId: item.entry.planId, day: item.entry.day)
            }
        } catch {
            errorText = error.localizedDescription
        }
    }

    private func formatDose(_ value: Double) -> String {
        value.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(value)) : String(value)
    }
}
