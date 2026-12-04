import SwiftUI
import MyMedsCore
import DesignSystem

/// Календарь-траектория (решения 31.10.2026): курс по дням. Сегодня — hero-блок
/// с общей сводкой и приёмами; остальные дни — компактные строки-«узлы» с
/// цветовым статусом (принято/частично/пропущено/пусто), тап раскрывает приёмы.
/// Нативный List: разделители, инсеты и динамический шрифт бесплатно.
struct TrajectoryView: View {
    @Environment(DataStore.self) private var store
    @State private var expanded: CivilDate?
    @State private var detailItem: DataStore.DayItem?
    @State private var errorText: String?
    @State private var model = TrajectoryModel.empty
    var openSettings: () -> Void = {}

    /// Всё дорогое считается один раз на смену данных, а не на каждый рендер.
    struct TrajectoryModel {
        var summaries: [Int: DaySummary] = [:]
        var futureDays: [CivilDate] = []
        var pastDays: [CivilDate] = []
        var today: CivilDate = .today()
        var courseStart: CivilDate?
        var streak: Int = 0
        static let empty = TrajectoryModel()
    }

    private var today: CivilDate { model.today }

    var body: some View {
        NavigationStack {
            Group {
                if model.courseStart == nil {
                    emptyState
                } else {
                    List {
                        Section {
                            todayHero
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                                .listRowInsets(EdgeInsets(top: 2, leading: 16, bottom: 10, trailing: 16))
                        }
                        if !model.futureDays.isEmpty {
                            Section("Впереди") {
                                ForEach(model.futureDays, id: \.daysSinceEpoch) { date in
                                    dayRow(date)
                                }
                            }
                        }
                        if !model.pastDays.isEmpty {
                            Section("История") {
                                ForEach(model.pastDays, id: \.daysSinceEpoch) { date in
                                    dayRow(date)
                                    if expanded == date {
                                        ForEach(store.items(on: date, today: today)) { item in
                                            IntakeRow(item: item,
                                                      onDetail: { detailItem = item },
                                                      onError: { errorText = $0 })
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Календарь")
            .task { rebuild() }
            .onChange(of: store.data) { _, _ in
                rebuild()
                NotificationSetup.reschedule()
            }
            .sheet(item: $detailItem) { DayDetailSheet(item: $0) }
            .alert("Ошибка", isPresented: errorBinding) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorText ?? "")
            }
        }
    }

    /// Один пересчёт на смену данных: дни курса + сводки + streak.
    private func rebuild() {
        let now = CivilDate.today()
        let start = store.data.plans.compactMap(\.startDate).min()
        let end = max(store.data.plans.compactMap { PlanStatus.lastDay(of: $0) }.max() ?? now, now)
        var future: [CivilDate] = []
        var d = now.adding(days: 1)
        while d <= end && future.count < 500 { future.append(d); d = d.adding(days: 1) }
        var past: [CivilDate] = []
        if let start {
            d = now.adding(days: -1)
            while d >= start && past.count < 500 { past.append(d); d = d.adding(days: -1) }
        }
        var summaries: [Int: DaySummary] = [:]
        if let start {
            summaries = Stats.trajectorySummaries(data: store.data, from: start, to: end, today: now)
        }
        model = TrajectoryModel(
            summaries: summaries,
            futureDays: future,
            pastDays: past,
            today: now,
            courseStart: start,
            streak: Analytics.currentStreak(data: store.data, today: now))
    }

    private var errorBinding: Binding<Bool> {
        Binding(get: { errorText != nil }, set: { if !$0 { errorText = nil } })
    }

    // MARK: - Сегодня

    private var todayHero: some View {
        let items = store.items(on: today, today: today)
        let taken = items.filter { $0.status == .taken }.count
        let progress = items.isEmpty ? 0 : Double(taken) / Double(items.count)
        return GlassCard {
            VStack(spacing: 14) {
                HStack(spacing: 16) {
                    GlassProgressRing(progress: progress, size: 78, caption: "сегодня")
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Сегодня")
                            .font(.title3.weight(.bold))
                            .foregroundStyle(.primary)
                        Text(Self.longDate.string(from: Self.date(today)))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text(items.isEmpty
                             ? "приёмов нет"
                             : "принято \(taken) из \(items.count)")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.primary)
                    }
                    Spacer(minLength: 0)
                    MascotView(streak: model.streak)
                }

                if items.isEmpty {
                    Text("На сегодня приёмов нет — создайте блок или импортируйте данные в настройках.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Button("Открыть настройки", action: openSettings)
                        .buttonStyle(.glass)
                } else {
                    Divider()
                    VStack(spacing: 0) {
                        ForEach(items) { item in
                            IntakeRow(item: item,
                                      onDetail: { detailItem = item },
                                      onError: { errorText = $0 })
                            if item.id != items.last?.id {
                                Divider().padding(.leading, 48)
                            }
                        }
                    }
                }
            }
        }
    }

    // MARK: - День

    private func dayRow(_ date: CivilDate) -> some View {
        let summary = model.summaries[date.daysSinceEpoch]
            ?? DaySummary(date: date, total: 0, taken: 0)
        let isExpanded = expanded == date
        let color = nodeColor(summary, date)
        return Button {
            withAnimation(Motion.statusChange) {
                expanded = isExpanded ? nil : date
            }
        } label: {
            HStack(spacing: 12) {
                Circle()
                    .fill(color)
                    .frame(width: 10, height: 10)
                VStack(alignment: .leading, spacing: 2) {
                    Text(dayTitle(date))
                        .font(.body)
                        .foregroundStyle(.primary)
                    Text(daySubtitle(date, summary))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                if summary.total > 0 {
                    Text("\(summary.taken)/\(summary.total)")
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(color)
                }
                Image(systemName: "chevron.down")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.tertiary)
                    .rotationEffect(.degrees(isExpanded ? 180 : 0))
            }
            .padding(.vertical, 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel("\(dayTitle(date)), \(daySubtitle(date, summary))")
        .accessibilityValue(isExpanded ? "развёрнуто" : "свёрнуто")
    }

    private func nodeColor(_ summary: DaySummary, _ date: CivilDate) -> Color {
        if date > today { return .secondary }
        guard summary.total > 0, let fraction = summary.fraction else {
            return .secondary.opacity(0.5)
        }
        if fraction >= 1 { return .green }
        if fraction >= 2.0 / 3.0 { return .green.opacity(0.8) }
        if fraction >= 1.0 / 3.0 { return .orange }
        if fraction > 0 { return .orange.opacity(0.8) }
        return .red
    }

    private func dayTitle(_ date: CivilDate) -> String {
        if date == today { return "Сегодня" }
        if date == today.adding(days: -1) { return "Вчера" }
        if date == today.adding(days: 1) { return "Завтра" }
        return Self.dayFormat.string(from: Self.date(date))
    }

    private func daySubtitle(_ date: CivilDate, _ summary: DaySummary) -> String {
        let weekday = Self.weekdayFormat.string(from: Self.date(date))
        guard summary.total > 0 else { return "\(weekday) · приёмов нет" }
        return "\(weekday) · \(summary.total) \(plural(summary.total)), принято \(summary.taken)"
    }

    private func plural(_ n: Int) -> String {
        let mod10 = n % 10, mod100 = n % 100
        if mod10 == 1 && mod100 != 11 { return "приём" }
        if (2...4).contains(mod10) && !(12...14).contains(mod100) { return "приёма" }
        return "приёмов"
    }

    private static let dayFormat: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.dateFormat = "d MMMM"
        return f
    }()

    private static let longDate: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.dateFormat = "d MMMM, EEEE"
        return f
    }()

    private static let weekdayFormat: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.dateFormat = "EEEE"
        return f
    }()

    private static func date(_ civil: CivilDate) -> Date {
        var comps = DateComponents()
        comps.year = civil.year
        comps.month = civil.month
        comps.day = civil.day
        return Calendar.current.date(from: comps) ?? .now
    }

    // MARK: - Пустое состояние

    private var emptyState: some View {
        VStack(spacing: 12) {
            Image(systemName: "calendar.badge.plus")
                .font(.largeTitle)
                .foregroundStyle(.secondary)
            Text("Курс ещё не начат")
                .font(.headline)
                .foregroundStyle(.primary)
            Text("Создайте блок или импортируйте бэкап — и здесь появится траектория приёма по дням.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("Открыть настройки", action: openSettings)
                .buttonStyle(.glass)
        }
        .padding(32)
    }
}
