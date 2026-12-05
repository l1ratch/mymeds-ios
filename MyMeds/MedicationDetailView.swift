import SwiftUI
import MyMedsCore
import DesignSystem

/// Раздел лекарства: параметры, кумулятивная доза (всегда, цель опциональна —
/// §7), список блоков этого лекарства. Нативные секции списка.
struct MedicationDetailView: View {
    let medication: Medication
    @Environment(DataStore.self) private var store
    @State private var editing = false

    private var today: CivilDate { .today() }

    private var plans: [Plan] {
        store.data.plans
            .filter { $0.medicationId == medication.id }
            .sorted {
                ($0.startDate?.daysSinceEpoch ?? Int.max) < ($1.startDate?.daysSinceEpoch ?? Int.max)
            }
    }

    var body: some View {
        List {
            Section {
                HStack(spacing: 10) {
                    Circle().fill(medication.accent).frame(width: 12, height: 12)
                    Text(medication.name)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.primary)
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 2)

                LabeledContent("Единица дозы", value: medication.unit.title)
                if let form = medication.form {
                    LabeledContent("Форма", value: form)
                }
                if let rule = medication.intakeRule {
                    LabeledContent("Приём", value: rule)
                }
                if let window = medication.notifyWindow {
                    LabeledContent("Напоминания") {
                        Text(String(format: "%02d:00–%02d:00, каждые %d мин",
                                    window.startHour, window.endHour, window.intervalMinutes))
                            .multilineTextAlignment(.trailing)
                    }
                }
            }

            Section {
                let cumulative = Stats.medicationCumulative(medicationId: medication.id,
                                                            data: store.data, today: today)
                let counts = Stats.medicationCounts(medicationId: medication.id,
                                                    data: store.data, today: today)
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(doseText(cumulative, unit: medication.unit))
                        .font(.system(.largeTitle, design: .rounded).weight(.bold))
                        .foregroundStyle(medication.accent)
                    if let target = medication.cumulativeTarget, target > 0 {
                        Text("\(Int((cumulative / target * 100).rounded()))% от \(doseText(target, unit: medication.unit))")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.vertical, 2)

                if let weight = medication.weightKg, weight > 0 {
                    LabeledContent("За курс",
                                   value: String(format: "%.1f %@/кг", cumulative / weight, medication.unit.title))
                }
                LabeledContent("Принято", value: "\(counts.taken)")
                LabeledContent("Пропущено", value: "\(counts.skipped)")
                LabeledContent("Без отметки", value: "\(counts.missed)")
            } header: {
                Text("Принято суммарно")
            } footer: {
                Text("Сумма фактически принятых доз по всем блокам этого лекарства. Цель не обязательна.")
            }

            Section("Блоки") {
                if plans.isEmpty {
                    Text("Планов нет — создайте блок в настройках или импортируйте medplan/1")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(plans) { plan in
                        NavigationLink {
                            PlanGridView(plan: plan)
                        } label: {
                            PlanRow(plan: plan, medication: medication)
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(medication.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Изменить") { editing = true }
            }
        }
        .sheet(isPresented: $editing) {
            MedicationEditSheet(medication: medication)
        }
    }
}

/// Строка блока: название, даты, прогресс и принятая доза этого блока.
struct PlanRow: View {
    let plan: Plan
    let medication: Medication
    @Environment(DataStore.self) private var store

    var body: some View {
        let stats = Stats.planStats(plan: plan, data: store.data)
        let state = PlanStatus.state(of: plan, on: .today())
        return VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Text(plan.name)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary)
                Spacer(minLength: 8)
                GlassBadge(label: state.label, icon: state.icon, color: state.color)
            }
            if let start = plan.startDate {
                Text("\(start.description) – \(PlanStatus.lastDay(of: plan)?.description ?? "—")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("не начат — черновик")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            ProgressView(value: stats.progress)
                .tint(medication.accent)
            HStack {
                Text("день \(stats.elapsedDays) из \(plan.durationDays)")
                Spacer()
                Text("\(stats.taken) принято · \(doseText(stats.cumulativeDose, unit: medication.unit))")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}
