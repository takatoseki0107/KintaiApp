import SwiftUI
import SwiftData

/// 給与・計算の設定
struct PayrollSettingsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Workplace.sortOrder) private var workplaces: [Workplace]
    @Query(sort: \Bonus.date) private var bonuses: [Bonus]
    @AppStorage(StorageKey.deductionRate) private var deductionRate = 0.2
    @State private var showWorkplaceSetup = false

    var body: some View {
        ScreenScaffold(title: "給与・計算の設定", showsBack: true) {
            SheetScroll(spacing: 14) {
                if let main = workplaces.first {
                    Text("\(main.name)の設定")
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundStyle(Palette.subText)
                        .padding(.leading, 4)

                    VStack(spacing: 0) {
                        NavigationLink { WorkplaceEditorView(workplace: main) } label: {
                            ValueRow(title: "\(main.payType.label)の設定", value: unitPayText(main))
                        }
                        RowDivider()
                        NavigationLink { WorkplaceEditorView(workplace: main) } label: {
                            ValueRow(title: "勤務区分の設定", value: categoryText(main))
                        }
                        RowDivider()
                        NavigationLink { WorkplaceEditorView(workplace: main) } label: {
                            ValueRow(title: "各種手当の設定", value: "深夜・残業・固定手当")
                        }
                        RowDivider()
                        NavigationLink { WorkplaceEditorView(workplace: main) } label: {
                            ValueRow(title: "交通費の設定", value: transportText(main))
                        }
                        RowDivider()
                        NavigationLink { BonusListView() } label: {
                            ValueRow(title: "賞与の設定", value: bonusText)
                        }
                        RowDivider()
                        NavigationLink { TaxSettingsView() } label: {
                            ValueRow(title: "税・控除の設定", value: "控除 \(Int(deductionRate * 100))%（概算）")
                        }
                    }
                    .card(padding: 2)
                }

                HStack {
                    Text("勤務先")
                        .font(.system(size: 16, weight: .heavy))
                    Spacer()
                    Button {
                        showWorkplaceSetup = true
                    } label: {
                        Label("追加", systemImage: "plus")
                            .font(.system(size: 12, weight: .heavy))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Capsule().fill(Palette.butter))
                    }
                }
                .foregroundStyle(Palette.ink)
                .padding(.top, 6)

                VStack(spacing: 0) {
                    if workplaces.isEmpty {
                        Text("まだ勤務先がありません。「追加」から登録しましょう。")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Palette.subText)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(16)
                    }
                    ForEach(Array(workplaces.enumerated()), id: \.element.persistentModelID) { index, wp in
                        if index > 0 { RowDivider() }
                        NavigationLink { WorkplaceEditorView(workplace: wp) } label: {
                            ValueRow(icon: "building.2", title: wp.name,
                                     value: "\(wp.payType.label)・締め\(dayText(wp.closingDay))・\(dayText(wp.payday))払い")
                        }
                    }
                }
                .card(padding: 2)

                Text("本業・副業など複数の勤務先を登録すると、ホームと分析で合算されます。")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Palette.subText)
                    .padding(.horizontal, 6)
            }
            .buttonStyle(.plain)
        }
        .sheet(isPresented: $showWorkplaceSetup) {
            WorkplaceSetupView()
        }
    }

    private var bonusText: String {
        let year = JPDate.calendar.component(.year, from: Date())
        let thisYear = bonuses.filter { JPDate.calendar.component(.year, from: $0.date) == year }
        guard !thisYear.isEmpty else { return bonuses.isEmpty ? "未登録" : "\(bonuses.count)件" }
        let months = thisYear.map { "\(JPDate.calendar.component(.month, from: $0.date))月" }
        return "年\(thisYear.count)回（\(months.joined(separator: "・"))）"
    }

    private func unitPayText(_ wp: Workplace) -> String {
        if wp.payType == .monthly { return wp.monthlySalary.yen }
        let pays = wp.workingCategories.map(\.unitPay)
        guard let maxPay = pays.max() else { return "未設定" }
        return maxPay.yen
    }

    private func categoryText(_ wp: Workplace) -> String {
        wp.workingCategories.prefix(3).map(\.name).joined(separator: " / ")
    }

    private func transportText(_ wp: Workplace) -> String {
        switch wp.transportMode {
        case .disabled: return "なし"
        case .perDay: return "日 \(wp.transportAmount.yen)"
        case .perMonth: return "月 \(wp.transportAmount.yen)"
        }
    }

    private func dayText(_ day: Int) -> String {
        day == 0 ? "月末" : "\(day)日"
    }

}

/// 勤務先の詳細設定（給与形態・勤務区分と単価・手当・交通費・給与期間）
struct WorkplaceEditorView: View {
    @Bindable var workplace: Workplace
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var confirmDelete = false
    @State private var editingCategory: ShiftCategory?

    var body: some View {
        ScreenScaffold(title: workplace.name.isEmpty ? "勤務先" : workplace.name, showsBack: true) {
            Form {
                Section("基本") {
                    LabeledContent("勤務先名") {
                        TextField("例：本業", text: $workplace.name)
                            .multilineTextAlignment(.trailing)
                    }
                    Picker("給与形態", selection: $workplace.payType) {
                        ForEach(PayType.allCases) { type in
                            Text(type.label).tag(type)
                        }
                    }
                    if workplace.payType == .monthly {
                        YenField(title: "月給", value: $workplace.monthlySalary)
                    }
                }

                Section {
                    ForEach(workplace.sortedCategories) { category in
                        Button {
                            editingCategory = category
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: category.kind.symbol)
                                    .foregroundStyle(category.kind.tint)
                                    .frame(width: 24)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(category.name).fontWeight(.bold)
                                    if category.kind != .off {
                                        Text(JPDate.timeRange(
                                            JPDate.interval(day: Date(), startMinutes: category.defaultStartMinutes, endMinutes: category.defaultEndMinutes).start,
                                            JPDate.interval(day: Date(), startMinutes: category.defaultStartMinutes, endMinutes: category.defaultEndMinutes).end))
                                            .font(.caption)
                                            .foregroundStyle(Palette.subText)
                                    }
                                }
                                Spacer()
                                if category.kind != .off && workplace.payType != .monthly {
                                    Text(category.unitPay.yen)
                                        .monospacedDigit()
                                        .fontWeight(.heavy)
                                }
                            }
                            .foregroundStyle(Palette.ink)
                        }
                    }
                    .onDelete(perform: deleteCategories)
                    Button {
                        addCategory()
                    } label: {
                        Label("勤務区分を追加", systemImage: "plus.circle.fill")
                    }
                } header: {
                    Text("勤務区分と単価")
                } footer: {
                    Text(workplace.payType == .hourly
                         ? "時給として計算します（実働時間 × 時給）。"
                         : workplace.payType == .daily ? "1回の勤務ごとの日給として計算します。" : "月給の場合、区分の単価は使いません。")
                }

                Section {
                    Toggle("深夜手当（22時〜翌5時）", isOn: $workplace.nightPremiumEnabled)
                    if workplace.nightPremiumEnabled {
                        percentStepper("割増率", value: $workplace.nightPremiumRate)
                    }
                    Toggle("残業手当（1日8時間超）", isOn: $workplace.overtimeEnabled)
                    if workplace.overtimeEnabled {
                        percentStepper("割増率", value: $workplace.overtimeRate)
                    }
                    YenField(title: "固定手当（月額）", value: $workplace.monthlyAllowance)
                } header: {
                    Text("手当")
                } footer: {
                    Text("深夜・残業の割増は時給の勤務先に適用されます。資格手当などはシフトごとにも追加できます。")
                }

                Section("交通費") {
                    Picker("支給方法", selection: $workplace.transportMode) {
                        ForEach(TransportMode.allCases) { mode in
                            Text(mode.label).tag(mode)
                        }
                    }
                    if workplace.transportMode != .disabled {
                        YenField(title: workplace.transportMode == .perDay ? "1日あたり" : "月額", value: $workplace.transportAmount)
                    }
                }

                Section {
                    Picker("締め日", selection: $workplace.closingDay) {
                        Text("月末").tag(0)
                        ForEach(1...28, id: \.self) { day in
                            Text("\(day)日").tag(day)
                        }
                    }
                    Picker("給料日", selection: $workplace.payday) {
                        Text("月末").tag(0)
                        ForEach(1...31, id: \.self) { day in
                            Text("\(day)日").tag(day)
                        }
                    }
                } header: {
                    Text("給与期間")
                } footer: {
                    Text("給料日になるとホーム画面でお知らせします。集計は勤務開始日の月で行います。")
                }

                Section {
                    Button("この勤務先を削除", role: .destructive) { confirmDelete = true }
                } footer: {
                    Text("この勤務先の勤務記録と賞与もすべて削除されます。")
                }
            }
            .ivoryForm()
            .contentMargins(.top, 20, for: .scrollContent)
        }
        .sheet(item: $editingCategory) { category in
            CategoryEditorView(category: category, payType: workplace.payType)
        }
        .confirmationDialog("「\(workplace.name)」を削除しますか？", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("削除", role: .destructive) {
                // 画面を閉じてから削除する（表示中のモデルを消さないため）
                let target = workplace
                let modelContext = context
                dismiss()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    modelContext.delete(target)
                    try? modelContext.save()
                }
            }
        }
        .onDisappear { try? context.save() }
    }

    private func percentStepper(_ title: String, value: Binding<Double>) -> some View {
        Stepper(value: value, in: 0...1, step: 0.05) {
            HStack {
                Text(title)
                Spacer()
                Text("\(Int((value.wrappedValue * 100).rounded()))%")
                    .monospacedDigit()
            }
        }
    }

    private func addCategory() {
        let order = (workplace.categories.map(\.sortOrder).max() ?? 0) + 1
        let category = ShiftCategory(name: "新しい区分", kind: .day,
                                     unitPay: workplace.payType == .hourly ? 1_200 : 8_000,
                                     defaultStartMinutes: 9 * 60, defaultEndMinutes: 18 * 60,
                                     defaultBreakMinutes: 0, sortOrder: order)
        context.insert(category)
        category.workplace = workplace
        try? context.save()
        editingCategory = category
    }

    private func deleteCategories(at offsets: IndexSet) {
        let sorted = workplace.sortedCategories
        for index in offsets where index < sorted.count {
            context.delete(sorted[index])
        }
        try? context.save()
    }
}

/// 勤務区分の編集
struct CategoryEditorView: View {
    @Bindable var category: ShiftCategory
    let payType: PayType
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("区分") {
                    LabeledContent("名前") {
                        TextField("例：夜勤", text: $category.name)
                            .multilineTextAlignment(.trailing)
                    }
                    Picker("種類", selection: $category.kind) {
                        ForEach(ShiftKind.allCases) { kind in
                            Label(kind.label, systemImage: kind.symbol).tag(kind)
                        }
                    }
                }
                if category.kind != .off {
                    Section {
                        if payType != .monthly {
                            YenField(title: payType == .hourly ? "時給" : "日給", value: $category.unitPay)
                        }
                    } header: {
                        Text("単価")
                    } footer: {
                        if payType == .monthly {
                            Text("月給の勤務先では単価を使いません。")
                        }
                    }
                    Section {
                        DatePicker("開始", selection: minutesBinding($category.defaultStartMinutes), displayedComponents: .hourAndMinute)
                        DatePicker("終了", selection: minutesBinding($category.defaultEndMinutes), displayedComponents: .hourAndMinute)
                        Stepper(value: $category.defaultBreakMinutes, in: 0...240, step: 5) {
                            HStack {
                                Text("休憩")
                                Spacer()
                                Text("\(category.defaultBreakMinutes)分").monospacedDigit()
                            }
                        }
                    } header: {
                        Text("既定の勤務時間")
                    } footer: {
                        Text("シフト登録時の初期値になります。終了が開始より前なら翌日終了として扱います。")
                    }
                }
            }
            .ivoryForm()
            .navigationTitle("勤務区分")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完了") { dismiss() }.fontWeight(.bold)
                }
            }
        }
    }

    private func minutesBinding(_ minutes: Binding<Int>) -> Binding<Date> {
        Binding(
            get: { JPDate.date(on: Date(), minutes: minutes.wrappedValue) },
            set: { minutes.wrappedValue = JPDate.minutesOfDay($0) }
        )
    }
}

#Preview {
    NavigationStack { PayrollSettingsView() }
        .modelContainer(PreviewSupport.container)
}
