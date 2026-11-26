import SwiftUI
import Charts

struct ResultView: View {
    @EnvironmentObject private var manager: TimeManager
    @State private var year = StudyReports.localCalendar.component(.year, from: Date())
    @State private var selectedMonth: StudyPeriodSummary?
    @State private var showsResetConfirmation = false

    var body: some View {
        let reports = StudyReports(records: manager.archive.records)
        let yearDate = reports.calendar.date(from: DateComponents(year: year, month: 1, day: 1))!
        let months = reports.months(inYearContaining: yearDate)
        let years = reports.availableYears(containing: Date())
        List {
            Section {
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        Button { year -= 1 } label: { Image(systemName: "chevron.left").padding(8) }
                            .disabled(year <= years.lowerBound)
                            .accessibilityLabel("前の年").accessibilityIdentifier("previousReportYear")
                        Spacer()
                        Text("\(String(year))年").font(.headline).accessibilityIdentifier("reportYear")
                        Spacer()
                        Button { year += 1 } label: { Image(systemName: "chevron.right").padding(8) }
                            .disabled(year >= years.upperBound)
                            .accessibilityLabel("次の年").accessibilityIdentifier("nextReportYear")
                    }
                    .buttonStyle(.borderless)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("年間合計").font(.caption).foregroundStyle(.secondary)
                        Text(StudyTimeText.duration(months.reduce(0) { $0 + $1.studySeconds }))
                            .font(.title2.weight(.medium)).monospacedDigit()
                    }
                    StudyHistoryChart(periods: months, unit: .month, calendar: reports.calendar,
                                      selectedDate: selectedMonth?.start) { selectedMonth = $0 }
                    HStack {
                        Spacer(minLength: 8)
                        Menu {
                            ForEach(months) { month in
                                Button("\(reports.calendar.component(.month, from: month.start))月") { selectedMonth = month }
                            }
                        } label: { Label("月を選ぶ", systemImage: "calendar") }
                        .font(.subheadline).accessibilityIdentifier("chooseReportMonth")
                    }
                }
                .padding(.vertical, 8)
            } header: { Text("月別") }
            .studyListRow()
            Section("作業時間") {
                LabeledContent("累計", value: StudyTimeText.clock(manager.archive.totalStudySeconds))
                    .accessibilityIdentifier("totalStudyTime")
                LabeledContent("前回", value: StudyTimeText.clock(manager.archive.previousStudySeconds))
                    .accessibilityIdentifier("previousStudyTime")
                if manager.session.isActive {
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        LabeledContent("計測中", value: StudyTimeText.clock(manager.session.studySeconds(at: context.date)))
                    }
                }
            }
            .studyListRow()
            Section {
                if manager.archive.records.isEmpty {
                    ContentUnavailableView("記録なし", systemImage: "chart.bar")
                } else {
                    ForEach(manager.archive.records.prefix(30)) { record in
                        NavigationLink { StudyRecordDetailView(record: record) } label: { StudyRecordRow(record: record) }
                            .accessibilityIdentifier("recentRecord-\(record.id.uuidString)")
                    }
                }
            } header: { Text("最近の記録 · \(min(30, manager.archive.records.count))件") }
            .studyListRow()
            Section {
                Button("記録をリセット", role: .destructive) { showsResetConfirmation = true }
                    .disabled(manager.session.isActive || !manager.storageAvailable)
                    .accessibilityIdentifier("resetHistory")
            }
            .studyListRow()
        }
        .studyListBackground()
        .navigationTitle("記録")
        .sheet(item: $selectedMonth) { month in
            NavigationStack { MonthlyStudyDetailView(month: month.start) }
                .presentationDragIndicator(.visible)
        }
        .confirmationDialog("すべての記録を削除しますか？", isPresented: $showsResetConfirmation,
                            titleVisibility: .visible) {
            Button("すべて削除", role: .destructive, action: manager.resetHistory)
        } message: {
            Text("累計・前回の時間と全記録を削除します。この操作は取り消せません。")
        }
        .onChange(of: years) { _, range in year = min(max(year, range.lowerBound), range.upperBound) }
    }
}

private enum ReportChartPeriod {
    case month, day

    var component: Calendar.Component { self == .month ? .month : .day }
    var label: String { self == .month ? "月" : "日" }
    var plotIdentifier: String { self == .month ? "monthChartPlot" : "dayChartPlot" }
}

private struct StudyHistoryChart: View {
    let periods: [StudyPeriodSummary]
    let unit: ReportChartPeriod
    let calendar: Calendar
    let selectedDate: Date?
    let onSelect: (StudyPeriodSummary) -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var ticks: [Int] {
        if dynamicTypeSize.isAccessibilitySize { return [1, periods.count / 2, periods.count] }
        if unit == .month { return Array(1...12) }
        return [1, 5, 10, 15, 20, 25, periods.count]
    }

    var body: some View {
        let scale = StudyChartUnit(maximumSeconds: periods.map(\.studySeconds).max() ?? 0)
        let maximum = max(1, periods.map { scale.value(for: $0.studySeconds) }.max() ?? 0)
        Chart {
            ForEach(periods) { period in
                let color = Color.accentColor.opacity(selectedDate == nil || selectedDate == period.start ? 1 : 0.32)
                BarMark(x: .value(unit.label, String(calendar.component(unit.component, from: period.start))),
                        y: .value("作業時間", scale.value(for: period.studySeconds)), width: .ratio(0.65))
                    .foregroundStyle(LinearGradient(colors: [color.opacity(0.74), color],
                                                    startPoint: .top, endPoint: .bottom))
                    .cornerRadius(3)
                    .accessibilityLabel(unit == .month
                        ? "\(calendar.component(.month, from: period.start))月"
                        : "\(calendar.component(.month, from: period.start))月\(calendar.component(.day, from: period.start))日")
                    .accessibilityValue("\(StudyTimeText.duration(period.studySeconds))、\(period.recordCount)回の記録")
            }
            if let selectedDate {
                RuleMark(x: .value(unit.label, String(calendar.component(unit.component, from: selectedDate))))
                    .foregroundStyle(.secondary).lineStyle(StrokeStyle(lineWidth: 1, dash: [3]))
                    .accessibilityHidden(true)
            }
        }
        .chartXScale(domain: (1...periods.count).map { String($0) })
        .chartYScale(domain: 0...(maximum * 1.15))
        .chartXAxis {
            AxisMarks { value in
                if let label = value.as(String.self), let number = Int(label), ticks.contains(number) {
                    AxisTick()
                    AxisValueLabel { Text(label).fixedSize() }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.8)).foregroundStyle(StudyAppearance.rule)
                AxisValueLabel {
                    if let number = value.as(Double.self) {
                        Text(number.formatted(.number.precision(.fractionLength(0...1))))
                    }
                }
            }
        }
        .chartYAxisLabel(scale.label, position: .top, alignment: .leading)
        .chartXAxisLabel(unit.label, position: .bottom, alignment: .trailing)
        .chartOverlay { proxy in
            GeometryReader { geometry in
                if let anchor = proxy.plotFrame {
                    let frame = geometry[anchor]
                    Rectangle().fill(.clear).contentShape(Rectangle())
                        .frame(width: frame.width, height: frame.height)
                        .onTapGesture { location in
                            guard let value = proxy.value(atX: location.x, as: String.self),
                                  let number = Int(value) else { return }
                            let index = number - 1
                            guard periods.indices.contains(index) else { return }
                            onSelect(periods[index])
                        }
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(unit == .month ? "月別の作業時間グラフ" : "日別の作業時間グラフ")
                        .accessibilityHint(unit == .month ? "月を選ぶボタンからも詳細を確認できます" : "日を選ぶボタンからも詳細を確認できます")
                        .accessibilityIdentifier(unit.plotIdentifier)
                        .position(x: frame.midX, y: frame.midY)
                }
            }
        }
        .frame(height: dynamicTypeSize.isAccessibilitySize ? 260 : 210)
        .animation(reduceMotion ? nil : TimerMotion.selection, value: selectedDate)
    }
}

private struct MonthlyStudyDetailView: View {
    let month: Date
    @EnvironmentObject private var manager: TimeManager
    @Environment(\.dismiss) private var dismiss
    @State private var selectedDay: StudyPeriodSummary?

    var body: some View {
        let reports = StudyReports(records: manager.archive.records)
        let summary = reports.month(containing: month)
        let days = reports.days(inMonthContaining: month)
        let records = reports.records(in: selectedDay?.interval ?? summary.interval)
        let monthNumber = reports.calendar.component(.month, from: month)
        List {
            Section {
                VStack(alignment: .leading, spacing: 12) {
                    Text(StudyTimeText.duration(summary.studySeconds)).font(.largeTitle.weight(.medium)).monospacedDigit()
                        .accessibilityIdentifier("monthStudyTotal")
                    Text("\(summary.recordedDayCount)日間 · \(summary.recordCount)回の記録 · 休憩\(summary.breakCount)回")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                .padding(.vertical, 8)
            } header: { Text("月間合計") }
            .studyListRow()
            Section {
                VStack(alignment: .leading, spacing: 16) {
                    StudyHistoryChart(periods: days, unit: .day, calendar: reports.calendar,
                                      selectedDate: selectedDay?.start) { selectedDay = $0 }
                    HStack {
                        if selectedDay != nil {
                            Button("月全体を表示") { selectedDay = nil }
                                .accessibilityIdentifier("showWholeMonth")
                        }
                        Spacer(minLength: 8)
                        Menu {
                            ForEach(days) { day in
                                Button("\(reports.calendar.component(.day, from: day.start))日") { selectedDay = day }
                            }
                        } label: { Label("日を選ぶ", systemImage: "calendar") }
                        .accessibilityIdentifier("chooseReportDay")
                    }
                    .font(.subheadline)
                }
                .padding(.vertical, 8)
            } header: { Text("日別") }
            .studyListRow()
            Section {
                if let day = selectedDay {
                    LabeledContent("当日合計", value: StudyTimeText.duration(day.studySeconds))
                        .accessibilityIdentifier("dayStudyTotal")
                }
                if records.isEmpty {
                    ContentUnavailableView(selectedDay == nil ? "この月の記録はありません" : "この日の記録はありません",
                                           systemImage: "calendar")
                } else {
                    ForEach(records) { record in
                        NavigationLink { StudyRecordDetailView(record: record) } label: { StudyRecordRow(record: record) }
                            .accessibilityIdentifier("periodRecord-\(record.id.uuidString)")
                    }
                }
            } header: {
                if let day = selectedDay {
                    Text("\(monthNumber)月\(reports.calendar.component(.day, from: day.start))日の記録 · \(records.count)件")
                } else { Text("この月の記録 · \(records.count)件") }
            }
            .studyListRow()
        }
        .studyListBackground()
        .navigationTitle("\(String(reports.calendar.component(.year, from: month)))年\(monthNumber)月")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("閉じる") { dismiss() }.accessibilityIdentifier("closeMonthlyReport")
            }
        }
    }
}

private struct StudyRecordRow: View {
    let record: StudyRecord

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "checkmark.circle").foregroundStyle(.tint).padding(.top, 3)
            VStack(alignment: .leading, spacing: 5) {
                Text(record.endedAt.formatted(date: .abbreviated, time: .shortened)).font(.subheadline)
                Text("休憩 \(record.breakCount)回").font(.caption).foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            Text(StudyTimeText.duration(record.studySeconds)).font(.subheadline.weight(.semibold)).monospacedDigit()
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 4)
    }
}

private struct StudyRecordDetailView: View {
    let record: StudyRecord

    var body: some View {
        List {
            Section("作業") {
                LabeledContent("作業時間", value: StudyTimeText.clock(record.studySeconds))
                    .accessibilityIdentifier("recordStudyDuration")
                LabeledContent("休憩回数", value: "\(record.breakCount)回")
            }
            .studyListRow()
            Section {
                LabeledContent("開始", value: record.startedAt.formatted(.dateTime.year().month().day().hour().minute().second()))
                LabeledContent("終了", value: record.endedAt.formatted(.dateTime.year().month().day().hour().minute().second()))
            } header: { Text("日時") }
            .studyListRow()
        }
        .studyListBackground()
        .navigationTitle("記録の詳細").navigationBarTitleDisplayMode(.inline)
    }
}
