import SwiftUI
import MyMedsCore
import DesignSystem

/// Аналитика: hero-сводка за всю историю + нативные секции «серия и время»,
/// «по блокам», «по лекарствам». Дорогие свёртки считаются один раз на смену
/// данных (`AnalyticsModel`), а не на каждый рендер строки.
struct AnalyticsView: View {
    @Environment(DataStore.self) private var store
    @State private var summary = AnalyticsModel.empty

    struct AnalyticsModel {
        var adherence = AdherenceStats.empty
        var streak = 0
        var medianText = "—"
        var today: CivilDate = .today()
        static let empty = AnalyticsModel()
    }

    private var today: CivilDate { summary.today }
    private var adherence: AdherenceStats { summary.adherence }

    private var sortedPlans: [Plan] {
        store.data.plans.sorted {
            ($0.startDate?.daysSinceEpoch ?? Int.max) < ($1.startDate?.daysSinceEpoch ?? Int.max)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    hero
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 2, leading: 16, bottom: 10, trailing: 16))
                }
                Section("Серия и время") {
                    LabeledContent("Серия") {
                        Text(summary.streak == 0 ? "сброшена" : "\(summary.streak) дн.")
                            .foregroundStyle(summary.streak == 0 ? .secondary : .primary)
                    }
                    LabeledContent("Среднее время отметки", value: summary.medianText)
                }
                Section("По блокам") {
                    if sortedPlans.isEmpty {
                        emptyHint("Блоков пока нет — создайте блок в настройках")
                    } else {
                        ForEach(sortedPlans) { plan in
                            NavigationLink {
                                PlanGridView(plan: plan)
                            } label: {
                                blockRow(plan)
                            }
                        }
                    }
                }
                Section("По лекарствам") {
                    if store.data.medications.isEmpty {
                        emptyHint("Лекарств пока нет — добавьте в настройках")
                    } else {
                        ForEach(store.data.medications) { med in
                            medRow(med)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Аналитика")
            .task { rebuild() }
            .onChange(of: store.data) { _, _ in rebuild() }
        }
    }

    private func rebuild() {
        let now = CivilDate.today()
        let start = store.data.plans.compactMap(\.startDate).min() ?? now
        let medianText: String = {
            guard let minutes = Analytics.medianMarkMinutes(data: store.data) else { return "—" }
            return String(format: "%02d:%02d", minutes / 60, minutes % 60)
        }()
        summary = AnalyticsModel(
            adherence: Analytics.adherence(data: store.data, from: start, to: now, today: now),
            streak: Analytics.currentStreak(data: store.data, today: now),
            medianText: medianText,
            today: now)
    }

    private func emptyHint(_ text: String) -> some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.vertical, 2)
    }

    // MARK: - Hero

    private var hero: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 16) {
                    GlassProgressRing(progress: adherence.adherence ?? 0,
                                      size: 78,
                                      caption: "адгереция")
                    VStack(alignment: .leading, spacing: 3) {
                        Text(adherence.adherence == nil
                             ? "Нет решённых дней"
                             : "\(Int(((adherence.adherence ?? 0) * 100).rounded()))% дней принято")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(.primary)
                        Text("по всей истории курса")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text("принято \(adherence.taken) · пропущено \(adherence.skipped) · без отметки \(adherence.missed)")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - Блок

    private func blockRow(_ plan: Plan) -> some View {
        let stats = Stats.planStats(plan: plan, data: store.data, today: today)
        let med = store.medication(plan.medicationId)
        let state = PlanStatus.state(of: plan, on: today)
        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(plan.name)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.primary)
                if let med {
                    Text(med.name)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                GlassBadge(label: state.label, icon: state.icon, color: state.color)
            }
            ProgressView(value: stats.progress)
                .tint(med?.accent ?? Palette.primary)
            HStack {
                Text("день \(stats.elapsedDays) из \(plan.durationDays)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer(minLength: 8)
                Text("\(stats.taken) принято · \(doseText(stats.cumulativeDose, unit: med?.unit ?? .mg))")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }

    // MARK: - Лекарство (оверлеи §7)

    private func medRow(_ med: Medication) -> some View {
        let overlay = Analytics.overlay(medicationId: med.id, data: store.data, today: today)
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(med.name)
                    .font(.body.weight(.medium))
                    .foregroundStyle(.primary)
                Spacer(minLength: 8)
                Text(doseText(overlay.cumulativeDose, unit: med.unit))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            Text("за 14 дней ≈ \(doseText(overlay.avgDailyDose14, unit: med.unit))/день")
                .font(.caption)
                .foregroundStyle(.secondary)
            if let percent = overlay.percentOfTarget {
                HStack(spacing: 8) {
                    ProgressView(value: min(percent, 100) / 100)
                        .tint(med.accent)
                    Text("\(Int(percent))%")
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
            }
            if let mgkg = overlay.mgPerKgDay {
                Text(String(format: "%.2f %@/кг/день", mgkg, med.unit.title))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if let days = overlay.daysToTarget {
                Text(days == 0 ? "Цель достигнута" : "До цели ≈ \(days) дн.")
                    .font(.caption)
                    .foregroundStyle(days == 0 ? .green : .secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
