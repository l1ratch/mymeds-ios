import SwiftUI
import MyMedsCore
import DesignSystem

/// План (§12): дневная сетка с отметками; тап по дню — детали и правка дозы.
struct PlanGridView: View {
    let plan: Plan
    @Environment(DataStore.self) private var store
    @State private var detailItem: DataStore.DayItem?
    @State private var errorText: String?

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)
    private var medication: Medication? { store.medication(plan.medicationId) }

    var body: some View {
        ZStack {
            AppBackground()
            ScrollView {
                VStack(spacing: 16) {
                    headerCard
                    if plan.startDate == nil {
                        Text("План не начат — дата старта появится при активации")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.top, 24)
                    } else {
                        grid
                        legend
                    }
                }
                .padding(16)
                .padding(.bottom, 56)
            }
        }
        .navigationTitle(plan.name)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $detailItem) { DayDetailSheet(item: $0) }
        .alert("Ошибка", isPresented: Binding(get: { errorText != nil },
                                              set: { if !$0 { errorText = nil } })) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(errorText ?? "")
        }
    }

    private var headerCard: some View {
        let stats = Stats.planStats(plan: plan, data: store.data)
        let state = PlanStatus.state(of: plan, on: .today())
        let unit = medication?.unit ?? .mg
        return GlassCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    if let med = medication {
                        Circle().fill(med.accent).frame(width: 10, height: 10)
                    }
                    Text(plan.name)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Spacer(minLength: 8)
                    GlassBadge(label: state.label, icon: state.icon, color: state.color)
                }
                if let start = plan.startDate, let last = PlanStatus.lastDay(of: plan) {
                    Text("\(start.description) – \(last.description)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                if let stopped = plan.stoppedAt {
                    Text("остановлен \(stopped.description)")
                        .font(.footnote)
                        .foregroundStyle(.orange)
                }
                ProgressView(value: stats.progress)
                    .tint(medication?.accent ?? Palette.primary)
                HStack {
                    Text("день \(stats.elapsedDays) из \(plan.durationDays)")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text(doseText(stats.cumulativeDose, unit: unit))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
                HStack(spacing: 8) {
                    GlassBadge(label: "\(stats.taken) принято", icon: "checkmark", color: .green)
                    GlassBadge(label: "\(stats.skipped) пропущено", icon: "xmark", color: .orange)
                    GlassBadge(label: "\(stats.missed) без отметки", icon: "exclamationmark", color: .red)
                    Spacer(minLength: 0)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private var grid: some View {
        LazyVGrid(columns: columns, spacing: 6) {
            ForEach(1...plan.durationDays, id: \.self) { day in
                dayCell(day)
            }
        }
    }

    private func dayCell(_ day: Int) -> some View {
        let slot = plan.schedule[day]
        let item = store.item(planId: plan.id, day: day)
        let hasDose = (slot?.dose ?? 0) > 0
        let tint = item?.status.color
        return Button {
            if let item { detailItem = item }
        } label: {
            VStack(spacing: 3) {
                Text("\(day)")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
                if hasDose {
                    Circle()
                        .fill(tint ?? Color.secondary.opacity(0.4))
                        .frame(width: 8, height: 8)
                    Text(shortDose(item?.plannedDose ?? slot?.dose ?? 0))
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.primary)
                } else {
                    Text("—")
                        .font(.system(size: 11))
                        .foregroundStyle(.tertiary)
                    Spacer().frame(height: 6)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 50)
            .liquidGlass(cornerRadius: Radius.cell,
                         tint: hasDose ? tint?.opacity(0.14) : nil)
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(item == nil)
    }

    private var legend: some View {
        HStack(spacing: 12) {
            legendItem(.green, "принято")
            legendItem(.orange, "пропущено")
            legendItem(.red, "без отметки")
            legendItem(.secondary.opacity(0.4), "ожидает")
            Spacer(minLength: 0)
        }
        .font(.system(size: 10))
        .foregroundStyle(.secondary)
    }

    private func legendItem(_ color: Color, _ label: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(label)
        }
    }

    private func shortDose(_ value: Double) -> String {
        value.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(value)) : String(value)
    }
}
