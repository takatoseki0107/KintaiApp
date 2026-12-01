import SwiftUI
import SwiftData
import Charts

struct NamedAmount: Identifiable {
    let name: String
    let amount: Int
    var id: String { name }
}

struct MonthPoint: Identifiable {
    let month: Date
    let amount: Int
    let isSelected: Bool
    var id: Date { month }
    var label: String { JPDate.monthLabel(month) }
}

/// 収入分析
struct AnalysisView: View {
    @Query(sort: \Shift.start) private var shifts: [Shift]
    @Query(sort: \Workplace.sortOrder) private var workplaces: [Workplace]
    @Query(sort: \Bonus.date) private var bonuses: [Bonus]
    @AppStorage(StorageKey.monthlyIncomeGoal) private var monthlyGoal = 0
    @AppStorage(StorageKey.deductionRate) private var deductionRate = 0.2

    /// グラフの右端の月（月メニューで選ぶ）
    @State private var windowEnd = JPDate.startOfMonth(Date())
    /// 内訳を見ている月（棒をタップで切り替え）
    @State private var month = JPDate.startOfMonth(Date())
    @State private var showGoalEditor = false
    @State private var showAnnual = false

    var body: some View {
        let current = monthSummary(month)
        let series = (0..<6).reversed().map { offset -> MonthPoint in
            let m = JPDate.addMonths(-offset, to: windowEnd)
            return MonthPoint(month: m, amount: monthSummary(m).gross, isSelected: m == month)
        }
        let annual = PayrollService.annualGross(year: month, shifts: shifts, workplaces: workplaces, bonuses: bonuses)
        let annualTotal = annual.reduce(0) { $0 + $1.gross }
        let rate = monthlyGoal > 0 ? Double(current.gross) / Double(monthlyGoal) : 0

        SheetScroll(spacing: 16, topPadding: 14) {
            chartCard(summary: current, series: series)

            VStack(spacing: 0) {
                Button { showGoalEditor = true } label: {
                    ValueRow(icon: "calendar", title: "月収目標",
                             value: monthlyGoal > 0 ? monthlyGoal.yen : "未設定",
                             emphasizeValue: monthlyGoal > 0)
                }
                RowDivider()
                // 達成率は月収目標を設定しているときだけ
                if monthlyGoal > 0 {
                    Button { showGoalEditor = true } label: {
                        ValueRow(icon: "target", title: "達成率", value: rate.percentText, emphasizeValue: true)
                    }
                    RowDivider()
                }
                Button { showAnnual = true } label: {
                    ValueRow(icon: "chart.line.uptrend.xyaxis", title: "年間の合計", value: annualTotal.yen, emphasizeValue: true)
                }
            }
            .buttonStyle(.plain)
            .card(padding: 4)

            workCard(summary: current)
            if workplaces.count > 1 {
                workplaceCard(summary: current)
            }
        }
        .sheet(isPresented: $showGoalEditor) {
            IncomeGoalEditor()
                .presentationDetents([.medium])
        }
        .sheet(isPresented: $showAnnual) {
            AnnualSheet(year: month, months: annual)
                .presentationDetents([.large])
        }
    }

    private func monthSummary(_ date: Date) -> PaySummary {
        PayrollService.summary(month: date, shifts: shifts, workplaces: workplaces, bonuses: bonuses)
    }

    // MARK: - グラフ

    private func chartCard(summary: PaySummary, series: [MonthPoint]) -> some View {
        let maxAmount = max(series.map(\.amount).max() ?? 0, 100_000)
        let upper = Int((Double(maxAmount) * 1.15 / 100_000).rounded(.up)) * 100_000

        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("月の収入分析（額面）")
                    .font(.system(size: 13, weight: .bold))
                Spacer()
                Menu {
                    ForEach(-11...1, id: \.self) { offset in
                        let m = JPDate.addMonths(offset, to: JPDate.startOfMonth(Date()))
                        Button(JPDate.yearMonth(m)) {
                            withAnimation(.snappy) {
                                windowEnd = m
                                month = m
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 3) {
                        Text(JPDate.yearMonth(month))
                        Image(systemName: "chevron.down")
                    }
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundStyle(Palette.ink)
                }
            }

            Text(summary.gross.yen)
                .font(.system(size: 34, weight: .black))
                .monospacedDigit()
                .contentTransition(.numericText())

            Chart(series) { point in
                BarMark(
                    x: .value("月", point.label),
                    y: .value("金額", point.amount),
                    width: .ratio(0.55)
                )
                .cornerRadius(4)
                .foregroundStyle(point.isSelected ? Palette.butterDeep : Palette.butter.opacity(0.45))
                .annotation(position: .top, spacing: 3) {
                    if point.isSelected {
                        Text(shortYen(point.amount))
                            .font(.system(size: 10, weight: .heavy))
                            .monospacedDigit()
                            .foregroundStyle(Palette.ink)
                    }
                }
            }
            .chartYScale(domain: 0...upper)
            .chartYAxis {
                AxisMarks(position: .leading, values: .stride(by: Double(axisStep(upper)))) { value in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                        .foregroundStyle(Palette.line)
                    AxisValueLabel {
                        if let v = value.as(Double.self) {
                            Text(v < 1 ? "0" : "\(Int(v) / 10_000)万")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(Palette.subText)
                        }
                    }
                }
            }
            .chartXAxis {
                AxisMarks { _ in
                    AxisValueLabel()
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.ink)
                }
            }
            .chartOverlay { proxy in
                // 棒をタップすると、その月の内訳に切り替える
                GeometryReader { geo in
                    Rectangle()
                        .fill(Color.clear)
                        .contentShape(Rectangle())
                        .onTapGesture { location in
                            guard let plot = proxy.plotFrame else { return }
                            let x = location.x - geo[plot].origin.x
                            guard let label: String = proxy.value(atX: x),
                                  let tapped = series.first(where: { $0.label == label }) else { return }
                            withAnimation(.snappy) { month = tapped.month }
                        }
                }
            }
            .frame(height: 180)
            .animation(.snappy, value: month)
            .sensoryFeedback(.selection, trigger: month)

            Text("棒をタップすると、その月の内訳が見られます")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(Palette.subText)
                .frame(maxWidth: .infinity, alignment: .center)

            RowDivider().padding(.horizontal, -14)

            breakdownSection(summary: summary)
        }
        .foregroundStyle(Palette.ink)
        .card(padding: 18)
    }

    /// 12.3万 / 8,000円 のような短い表記（棒の上に出す）
    private func shortYen(_ amount: Int) -> String {
        if amount >= 10_000 {
            let man = Double(amount) / 10_000
            return man >= 100 ? "\(Int(man.rounded()))万" : String(format: "%.1f万", man)
        }
        return amount.yen
    }

    private func axisStep(_ upper: Int) -> Int {
        upper <= 600_000 ? 100_000 : (upper <= 1_200_000 ? 200_000 : 500_000)
    }

    // MARK: - 支給内訳（グラフの下に表示）

    private func breakdownSection(summary: PaySummary) -> some View {
        var items: [NamedAmount] = summary.byCategory
            .sorted { $0.value > $1.value }
            .map { NamedAmount(name: $0.key, amount: $0.value) }
        if summary.monthlySalary > 0 { items.append(NamedAmount(name: "月給", amount: summary.monthlySalary)) }
        if summary.nightPremium > 0 { items.append(NamedAmount(name: "深夜手当", amount: summary.nightPremium)) }
        if summary.overtimePremium > 0 { items.append(NamedAmount(name: "残業手当", amount: summary.overtimePremium)) }
        if summary.allowance > 0 { items.append(NamedAmount(name: "手当", amount: summary.allowance)) }
        if summary.bonus > 0 { items.append(NamedAmount(name: "賞与", amount: summary.bonus)) }
        let total = max(summary.gross, 1)
        let takeHome = Int(Double(summary.gross) * (1 - deductionRate))

        return VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("\(JPDate.monthLabel(month))の内訳")
                    .font(.system(size: 15, weight: .heavy))
                Spacer()
                Text("出勤 \(summary.workCount)日")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Palette.subText)
            }
            if items.isEmpty {
                Text("この月の給与データはありません")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Palette.subText)
            }
            ForEach(items) { item in
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text(item.name).font(.system(size: 13, weight: .bold))
                        Spacer()
                        Text(item.amount.yen).font(.system(size: 13, weight: .heavy)).monospacedDigit()
                    }
                    ButterProgressBar(value: Double(item.amount) / Double(total), height: 6)
                }
            }
            RowDivider().padding(.horizontal, -14)
            HStack {
                Text("交通費（額面外）").font(.system(size: 12, weight: .bold))
                Spacer()
                Text(summary.transport.yen).font(.system(size: 12, weight: .heavy)).monospacedDigit()
            }
            .foregroundStyle(Palette.subText)
            HStack {
                Text("手取り概算（控除 \(Int(deductionRate * 100))%）").font(.system(size: 12, weight: .bold))
                Spacer()
                Text(takeHome.yen).font(.system(size: 12, weight: .heavy)).monospacedDigit()
            }
            .foregroundStyle(Palette.subText)
        }
        .id(month)
        .transition(.opacity)
    }

    // MARK: - 勤務実績

    private func workCard(summary: PaySummary) -> some View {
        let hours = Double(summary.workedMinutes) / 60
        let perHour = hours > 0 ? Int(Double(summary.base + summary.nightPremium + summary.overtimePremium) / hours) : 0

        return VStack(alignment: .leading, spacing: 12) {
            Text("勤務実績")
                .font(.system(size: 15, weight: .heavy))
            HStack(spacing: 10) {
                StatTile(icon: "calendar", title: "勤務回数", value: "\(summary.workCount)回")
                StatTile(icon: "clock", title: "勤務時間", value: String(format: "%.1fh", hours))
                StatTile(icon: "yensign.circle", title: "平均時給", value: perHour.yen)
            }
        }
        .foregroundStyle(Palette.ink)
        .card(padding: 18, fill: Color(hex: 0xF4F0E8))
    }

    // MARK: - 勤務先別

    private func workplaceCard(summary: PaySummary) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("勤務先別")
                .font(.system(size: 15, weight: .heavy))
            ForEach(summary.byWorkplace.sorted { $0.value > $1.value }.map { NamedAmount(name: $0.key, amount: $0.value) }) { item in
                HStack {
                    Text(item.name).font(.system(size: 13, weight: .bold))
                    Spacer()
                    Text(item.amount.yen).font(.system(size: 13, weight: .heavy)).monospacedDigit()
                }
            }
        }
        .foregroundStyle(Palette.ink)
        .card(padding: 18)
    }
}

/// 月収・年収の目標設定
struct IncomeGoalEditor: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage(StorageKey.monthlyIncomeGoal) private var monthlyGoal = 0
    @AppStorage(StorageKey.annualIncomeGoal) private var annualGoal = 0

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    YenField(title: "月収目標", value: $monthlyGoal)
                    YenField(title: "年収目標", value: $annualGoal)
                } footer: {
                    Text("設定すると、給与見込み（額面）に対する達成率をホームと分析に表示します。0円にすると表示しません。")
                }
                Section {
                    Button("年収目標を月収目標×12にする") {
                        annualGoal = monthlyGoal * 12
                    }
                }
            }
            .ivoryForm()
            .navigationTitle("収入目標")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完了") { dismiss() }.fontWeight(.bold)
                }
            }
        }
    }
}

/// 年間の月別一覧
struct AnnualSheet: View {
    let year: Date
    let months: [MonthAmount]
    @Environment(\.dismiss) private var dismiss
    @AppStorage(StorageKey.annualIncomeGoal) private var annualGoal = 0

    var body: some View {
        let total = months.reduce(0) { $0 + $1.gross }
        let rate = annualGoal > 0 ? Double(total) / Double(annualGoal) : 0

        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("\(JPDate.format(year, "yyyy"))年の合計（額面）")
                            .font(.system(size: 13, weight: .bold))
                        Text(total.yen)
                            .font(.system(size: 30, weight: .black))
                            .monospacedDigit()
                        // 年収目標は設定しているときだけ表示する
                        if annualGoal > 0 {
                            HStack {
                                Text("年収目標 \(annualGoal.yen)")
                                Spacer()
                                Text(rate.percentText).fontWeight(.heavy)
                            }
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Palette.subText)
                            ButterProgressBar(value: rate, height: 8)
                        }
                    }
                    .padding(.vertical, 6)
                }
                Section("月別") {
                    ForEach(months) { item in
                        HStack {
                            Text(JPDate.monthLabel(item.month))
                                .fontWeight(.bold)
                            Spacer()
                            Text(item.gross.yen)
                                .monospacedDigit()
                                .foregroundStyle(item.gross == 0 ? Palette.gray : Palette.ink)
                        }
                    }
                }
            }
            .ivoryForm()
            .navigationTitle("年間の推移")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("閉じる") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    AnalysisView()
        .modelContainer(PreviewSupport.container)
}
