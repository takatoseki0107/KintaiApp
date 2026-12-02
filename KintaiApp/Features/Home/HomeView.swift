import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @Query(sort: \Shift.start) private var shifts: [Shift]
    @Query(sort: \Workplace.sortOrder) private var workplaces: [Workplace]
    @Query(sort: \Bonus.date) private var bonuses: [Bonus]
    @Query(sort: \SavingGoal.createdAt) private var goals: [SavingGoal]
    @AppStorage(StorageKey.monthlyIncomeGoal) private var monthlyGoal = 0
    @State private var editorTarget: ShiftEditorTarget?
    @State private var showWorkplaceSetup = false
    /// 給料日の紙吹雪（その日に一度だけ）
    @AppStorage(StorageKey.lastPaydayCelebration) private var lastCelebration = ""
    @State private var confettiStart: Date?

    /// カードから覗く猫の高さ
    private let peekHeight: CGFloat = 84

    var body: some View {
        let summary = PayrollService.summary(month: Date(), shifts: shifts, workplaces: workplaces, bonuses: bonuses)
        let rate = monthlyGoal > 0 ? Double(summary.gross) / Double(monthlyGoal) : 0

        ScreenScaffold(title: "ホーム") {
            // 猫の耳がヘッダーの波に隠れないよう、波の高さ分あけてから始める
            SheetScroll(spacing: 18, topPadding: 32) {
                if workplaces.contains(where: \.isSample) {
                    sampleNotice
                }

                ZStack(alignment: .topTrailing) {
                    forecastCard(summary: summary, rate: rate)
                        .padding(.top, peekHeight * PeekCatArt.edgeRatio)
                    CatPeekView(height: peekHeight)
                        .padding(.trailing, 56)
                }

                paydaySection

                HStack(spacing: 10) {
                    StatTile(icon: "sun.max", iconColor: ShiftKind.day.tint, title: "日勤",
                             value: "\(summary.count(.day))回")
                    StatTile(icon: "moon", iconColor: Palette.ink, title: "夜勤",
                             value: "\(summary.count(.night))回")
                    StatTile(icon: "clock", iconColor: Palette.ink, title: "勤務時間",
                             value: "\(summary.workedMinutes / 60)h")
                }

                if workplaces.isEmpty {
                    // はじめて使うとき：まず勤務先を登録してもらう
                    welcomeCard
                }

                SectionHeader(title: "最近の勤務") { router.open(.shift) }
                recentShiftsCard

                SectionHeader(title: "今月の目標") {
                    router.analysisMode = .goal
                    router.open(.analysis)
                }
                goalCard
            }
        }
        .sheet(item: $editorTarget) { target in
            switch target {
            case .new(let date): ShiftEditorView(mode: .new(date))
            case .edit(let shift): ShiftEditorView(mode: .edit(shift))
            }
        }
        .sheet(isPresented: $showWorkplaceSetup) {
            WorkplaceSetupView()
        }
        .overlay {
            if let confettiStart {
                ConfettiBurst(startDate: confettiStart)
                    .ignoresSafeArea()
            }
        }
        .onAppear(perform: celebratePaydayIfNeeded)
    }

    // MARK: - 給料見込みの見出し

    /// 今月の勤務分を受け取る月（翌月）
    private var payMonth: Date {
        JPDate.addMonths(1, to: JPDate.startOfMonth(Date()))
    }

    /// 「12月の勤務分・1月25日（月）支給予定」
    private var payInfoText: String {
        let workMonth = JPDate.format(Date(), "M月")
        let paydays = Set(workplaces.map { PaydayService.payday(day: $0.payday, inMonthOf: payMonth) })
        guard paydays.count == 1, let payday = paydays.first else {
            return "\(workMonth)の勤務分"
        }
        return "\(workMonth)の勤務分・\(JPDate.monthDayWeek(payday))支給予定"
    }

    // MARK: - はじめての案内

    private var welcomeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Image(systemName: "building.2.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(Palette.butterDeep)
                Text("まずは勤務先を登録しましょう")
                    .font(.system(size: 16, weight: .heavy))
            }
            Text("勤務先の名前と日給（時給）、給料日を登録すると、出勤した日を記録して今月いくら稼いだかが分かるようになります。")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Palette.subText)
                .fixedSize(horizontal: false, vertical: true)
            Button {
                showWorkplaceSetup = true
            } label: {
                Label("勤務先を登録する", systemImage: "plus")
            }
            .buttonStyle(ButterButtonStyle())

            // 入力せずに一通りの画面を見たい人向け
            Button {
                withAnimation(.snappy) { DemoData.insert(into: context) }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "sparkles")
                    Text("サンプルデータで試してみる")
                        .underline()
                }
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(Palette.subText)
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.plain)
            .padding(.top, 2)
        }
        .foregroundStyle(Palette.ink)
        .card(padding: 18)
    }

    /// サンプルデータを表示中のお知らせ（すぐ消せるように）
    private var sampleNotice: some View {
        HStack(spacing: 8) {
            Image(systemName: "sparkles")
                .foregroundStyle(Palette.butterDeep)
            Text("サンプルデータを表示中")
                .font(.system(size: 12, weight: .bold))
            Spacer(minLength: 0)
            Button {
                withAnimation(.snappy) { DemoData.remove(from: context) }
            } label: {
                Text("消す")
                    .font(.system(size: 12, weight: .heavy))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 5)
                    .background(Capsule().fill(Palette.chip))
            }
            .buttonStyle(.plain)
        }
        .foregroundStyle(Palette.ink)
        .padding(.horizontal, 14)
        .padding(.vertical, 9)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Palette.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .stroke(Palette.line, lineWidth: 1)
        )
    }

    // MARK: - 給料日

    /// 今日が給料日の勤務先
    private var paydayWorkplacesToday: [Workplace] {
        workplaces.filter { PaydayService.isPayday(day: $0.payday, on: Date()) }
    }

    @ViewBuilder
    private var paydaySection: some View {
        let today = paydayWorkplacesToday
        if !today.isEmpty {
            PaydayBanner(workplaceNames: today.map(\.name),
                         workMonth: lastMonth,
                         gross: gross(workMonth: lastMonth, names: today.map(\.name)))
        } else if let next = nextPayday {
            // 翌月払いなので、次の給料日に入るのはその前の月の勤務分
            let workMonth = JPDate.addMonths(-1, to: JPDate.startOfMonth(next.date))
            NextPaydayRow(date: next.date,
                          daysLeft: next.days,
                          workplaceNames: next.names,
                          workMonth: workMonth,
                          gross: gross(workMonth: workMonth, names: next.names))
        }
    }

    /// いちばん近い給料日と、その日が給料日の勤務先
    private var nextPayday: (date: Date, days: Int, names: [String])? {
        let now = Date()
        let dates = workplaces.map { (wp: $0, date: PaydayService.nextPayday(day: $0.payday, from: now)) }
        guard let soonest = dates.map({ $0.date }).min() else { return nil }
        let names = dates.filter { JPDate.calendar.isDate($0.date, inSameDayAs: soonest) }.map { $0.wp.name }
        return (soonest, PaydayService.daysUntil(soonest, from: now), names)
    }

    /// 先月（今日の給料日に支払われる勤務の月）
    private var lastMonth: Date {
        JPDate.addMonths(-1, to: JPDate.startOfMonth(Date()))
    }

    /// その月に働いた分の額面（給料日が同じ勤務先の合計。月末締め・翌月払いとした目安）
    private func gross(workMonth: Date, names: [String]) -> Int {
        let summary = PayrollService.summary(month: workMonth, shifts: shifts, workplaces: workplaces, bonuses: bonuses)
        return names.reduce(0) { $0 + (summary.byWorkplace[$1] ?? 0) }
    }

    /// 給料日にホームを開いたら、その日一度だけ紙吹雪を降らせる
    private func celebratePaydayIfNeeded() {
        guard !paydayWorkplacesToday.isEmpty else { return }
        let key = JPDate.ymd(Date())
        guard lastCelebration != key else { return }
        lastCelebration = key
        confettiStart = Date()
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) {
            confettiStart = nil
        }
    }

    // MARK: - 給与見込みカード

    private func forecastCard(summary: PaySummary, rate: Double) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    // 今月の勤務分は来月の給料日に支払われる（翌月払い）ので、受け取る月で表示する
                    Text("\(JPDate.format(payMonth, "M月"))の給料見込み（額面）")
                        .font(.system(size: 13, weight: .bold))
                    Text(payInfoText)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Palette.subText)
                    Text(summary.gross.yen)
                        .font(.system(size: 36, weight: .black))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .contentTransition(.numericText())
                }
                Spacer()
            }
            // 月収目標は設定しているときだけ表示する
            if monthlyGoal > 0 {
                HStack {
                    Text("月収目標 \(monthlyGoal.yen)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Palette.subText)
                    Spacer()
                    Text(rate.percentText)
                        .font(.system(size: 15, weight: .heavy))
                        .monospacedDigit()
                }
                ButterProgressBar(value: rate, height: 11, track: .white)
            }
        }
        .foregroundStyle(Palette.ink)
        .card(padding: 18, fill: LinearGradient(colors: [Palette.butterPale, Color(hex: 0xFFF8E6)],
                                                startPoint: .topLeading, endPoint: .bottomTrailing))
    }

    // MARK: - 最近の勤務

    /// 記録した勤務のうち、もう始まったものを新しい順に3件
    private var recentShifts: [Shift] {
        let now = Date()
        return shifts
            .filter { !$0.isOff && $0.start <= now }
            .sorted { $0.start > $1.start }
            .prefix(3)
            .map { $0 }
    }

    @ViewBuilder
    private var recentShiftsCard: some View {
        let recent = recentShifts
        if recent.isEmpty {
            // 記録はカレンダーから：タップでカレンダーへ
            Button { router.open(.shift) } label: {
                HStack(spacing: 8) {
                    Text("まだ勤務の記録がありません。カレンダーで働いた日をタップして記録しましょう。")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Palette.subText)
                        .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Palette.subText)
                }
                .card(padding: 16, fill: Color(hex: 0xF4F0E8))
            }
            .buttonStyle(.plain)
        } else {
            VStack(spacing: 0) {
                ForEach(Array(recent.enumerated()), id: \.element.persistentModelID) { index, shift in
                    if index > 0 { RowDivider() }
                    Button {
                        editorTarget = .edit(shift)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: shift.kind.symbol)
                                .font(.system(size: 18))
                                .foregroundStyle(shift.kind.tint)
                                .frame(width: 26)
                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    Text(JPDate.monthDayWeek(shift.start))
                                        .font(.system(size: 14, weight: .heavy))
                                    Text(shift.title)
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(Palette.subText)
                                }
                                Text("\(shift.workplace?.name ?? "")　\(JPDate.timeRange(shift.start, shift.end))")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(Palette.subText)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Text(shift.estimatedPay.gross.yen)
                                .font(.system(size: 14, weight: .heavy))
                                .monospacedDigit()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(Palette.gray)
                        }
                        .foregroundStyle(Palette.ink)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .card(padding: 2)
        }
    }

    // MARK: - 今月の目標

    @ViewBuilder
    private var goalCard: some View {
        if let goal = goals.first {
            HStack(spacing: 14) {
                GoalThumbnail(goal: goal, size: 58)
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(goal.name)
                                .font(.system(size: 15, weight: .heavy))
                                .lineLimit(1)
                            Text("目標 \(goal.targetAmount.yen)")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Palette.subText)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 0) {
                            Text("達成率")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(Palette.subText)
                            Text(goal.progress.percentText)
                                .font(.system(size: 18, weight: .heavy))
                                .monospacedDigit()
                        }
                    }
                    ButterProgressBar(value: goal.progress, height: 8)
                }
            }
            .foregroundStyle(Palette.ink)
            .card(padding: 14)
        } else {
            Button {
                router.analysisMode = .goal
                router.open(.analysis)
            } label: {
                Label("欲しいものや貯金目標を追加しましょう", systemImage: "plus.circle")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Palette.subText)
                    .card(padding: 16)
            }
            .buttonStyle(.plain)
        }
    }
}

#Preview {
    HomeView()
        .environment(AppRouter())
        .modelContainer(PreviewSupport.container)
}
