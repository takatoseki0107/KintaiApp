import SwiftUI
import SwiftData

/// 勤務の記録・編集
struct ShiftEditorView: View {
    enum Mode {
        case new(Date)
        case edit(Shift)
    }

    let mode: Mode

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Workplace.sortOrder) private var workplaces: [Workplace]

    @State private var workplace: Workplace?
    @State private var category: ShiftCategory?
    @State private var day: Date
    @State private var startTime: Date
    @State private var endTime: Date
    @State private var breakMinutes: Int
    @State private var extraAllowance: Int
    @State private var memo: String

    @State private var confirmDelete = false
    @State private var showWorkplaceSetup = false
    @State private var didApplyInitialDefaults = false

    init(mode: Mode) {
        self.mode = mode
        switch mode {
        case .new(let date):
            let dayStart = JPDate.calendar.startOfDay(for: date)
            _workplace = State(initialValue: nil)
            _category = State(initialValue: nil)
            _day = State(initialValue: dayStart)
            _startTime = State(initialValue: JPDate.date(on: dayStart, minutes: 9 * 60))
            _endTime = State(initialValue: JPDate.date(on: dayStart, minutes: 18 * 60))
            _breakMinutes = State(initialValue: 0)
            _extraAllowance = State(initialValue: 0)
            _memo = State(initialValue: "")
        case .edit(let shift):
            _workplace = State(initialValue: shift.workplace)
            _category = State(initialValue: shift.category)
            _day = State(initialValue: JPDate.calendar.startOfDay(for: shift.start))
            _startTime = State(initialValue: shift.start)
            _endTime = State(initialValue: shift.end)
            _breakMinutes = State(initialValue: shift.breakMinutes)
            _extraAllowance = State(initialValue: shift.extraAllowance)
            _memo = State(initialValue: shift.memo)
            _didApplyInitialDefaults = State(initialValue: true)
        }
    }

    private var isNew: Bool {
        if case .new = mode { return true }
        return false
    }

    private var isOff: Bool { category?.kind == .off }

    private var previewRange: (start: Date, end: Date) {
        JPDate.interval(day: day,
                        startMinutes: JPDate.minutesOfDay(startTime),
                        endMinutes: JPDate.minutesOfDay(endTime))
    }

    var body: some View {
        NavigationStack {
            Form {
                if workplaces.isEmpty {
                    // まだ勤務先がないときは、登録の案内だけを出す
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("まずは勤務先を登録しましょう")
                                .font(.headline)
                            Text("勤務先の名前と日給（時給）を登録すると、勤務を記録できるようになります。")
                                .font(.footnote)
                                .foregroundStyle(Palette.subText)
                        }
                        .padding(.vertical, 4)
                        Button {
                            showWorkplaceSetup = true
                        } label: {
                            Label("勤務先を登録する", systemImage: "plus.circle.fill")
                                .fontWeight(.bold)
                        }
                    }
                } else {
                Section {
                    Picker("勤務先", selection: $workplace) {
                        ForEach(workplaces) { wp in
                            Text(wp.name).tag(Optional(wp))
                        }
                    }
                    Button {
                        showWorkplaceSetup = true
                    } label: {
                        Label("新しい勤務先を追加", systemImage: "plus.circle.fill")
                    }
                    Picker("勤務区分", selection: $category) {
                        ForEach(workplace?.sortedCategories ?? []) { cat in
                            Label(cat.name, systemImage: cat.kind.symbol).tag(Optional(cat))
                        }
                    }
                } header: {
                    Text("勤務先・区分")
                } footer: {
                    Text("勤務先の名前・日給・勤務区分は「設定 > 給与・計算の設定」で変えられます。")
                }

                Section("日時") {
                    DatePicker("日付", selection: $day, displayedComponents: .date)
                        .environment(\.locale, JPDate.locale)
                    if !isOff {
                        DatePicker("開始", selection: $startTime, displayedComponents: .hourAndMinute)
                        HStack {
                            DatePicker("終了", selection: $endTime, displayedComponents: .hourAndMinute)
                        }
                        if JPDate.minutesOfDay(endTime) <= JPDate.minutesOfDay(startTime) {
                            Label("翌日に終了する勤務として登録します", systemImage: "moon.stars")
                                .font(.footnote)
                                .foregroundStyle(Palette.subText)
                        }
                        Stepper(value: $breakMinutes, in: 0...240, step: 5) {
                            HStack {
                                Text("休憩")
                                Spacer()
                                Text("\(breakMinutes)分").monospacedDigit()
                            }
                        }
                    }
                }

                if !isOff {
                    Section {
                        YenField(title: "この日の手当", value: $extraAllowance)
                        HStack {
                            Text("給与見込み")
                            Spacer()
                            Text(estimatedPay.yen)
                                .font(.headline)
                                .monospacedDigit()
                        }
                    } header: {
                        Text("給与")
                    } footer: {
                        Text("単価は「設定 > 給与・計算の設定」の勤務区分で変更できます。")
                    }
                }

                Section("メモ") {
                    TextField("メモ（任意）", text: $memo, axis: .vertical)
                        .lineLimit(1...4)
                }

                if case .edit = mode {
                    Section {
                        Button("この勤務を削除", role: .destructive) {
                            confirmDelete = true
                        }
                    }
                }
                }
            }
            .ivoryForm()
            .navigationTitle(isNew ? "勤務を記録" : "勤務を編集")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .fontWeight(.bold)
                        .disabled(workplace == nil || category == nil)
                }
            }
            .confirmationDialog("この勤務を削除しますか？", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("削除", role: .destructive) { deleteShift() }
            }
            .sheet(isPresented: $showWorkplaceSetup) {
                WorkplaceSetupView { created in
                    workplace = created
                    category = created.workingCategories.first
                    if isNew, let category { applyDefaults(from: category) }
                }
            }
            .onAppear(perform: applyInitialDefaults)
            .onChange(of: workplace) { _, newValue in
                guard let newValue, category?.workplace?.persistentModelID != newValue.persistentModelID else { return }
                category = newValue.workingCategories.first ?? newValue.sortedCategories.first
            }
            .onChange(of: category) { _, newValue in
                guard isNew, let newValue else { return }
                applyDefaults(from: newValue)
            }
        }
        .presentationDragIndicator(.visible)
    }

    private var estimatedPay: Int {
        guard let category else { return 0 }
        let range = previewRange
        let entry = WorkEntry(
            start: range.start,
            end: range.end,
            breakMinutes: breakMinutes,
            kind: category.kind,
            categoryName: category.name,
            workplaceName: workplace?.name ?? "",
            rule: PayRule(
                payType: workplace?.payType ?? .daily,
                unitPay: category.unitPay,
                nightPremiumEnabled: workplace?.nightPremiumEnabled ?? false,
                nightPremiumRate: workplace?.nightPremiumRate ?? 0.25,
                overtimeEnabled: workplace?.overtimeEnabled ?? false,
                overtimeRate: workplace?.overtimeRate ?? 0.25
            ),
            extraAllowance: extraAllowance
        )
        return PayrollCalculator.pay(for: entry, calendar: JPDate.calendar).gross
    }

    private func applyInitialDefaults() {
        guard !didApplyInitialDefaults else { return }
        didApplyInitialDefaults = true
        guard let wp = workplaces.first else { return }
        workplace = wp
        let preferred = wp.workingCategories.first { $0.kind == .night } ?? wp.workingCategories.first
        category = preferred
        if let preferred { applyDefaults(from: preferred) }
    }

    private func applyDefaults(from category: ShiftCategory) {
        startTime = JPDate.date(on: day, minutes: category.defaultStartMinutes)
        endTime = JPDate.date(on: day, minutes: category.defaultEndMinutes)
        breakMinutes = category.defaultBreakMinutes
    }

    private func save() {
        guard let workplace, let category else { return }

        let range: (start: Date, end: Date) = isOff
            ? (start: JPDate.calendar.startOfDay(for: day), end: JPDate.calendar.startOfDay(for: day))
            : JPDate.interval(day: day,
                              startMinutes: JPDate.minutesOfDay(startTime),
                              endMinutes: JPDate.minutesOfDay(endTime))

        if case .edit(let shift) = mode {
            shift.start = range.start
            shift.end = range.end
            shift.memo = memo
            shift.extraAllowance = extraAllowance
            shift.workplace = workplace
            shift.category = category
            shift.breakMinutes = isOff ? 0 : breakMinutes
        } else {
            let shift = Shift(start: range.start,
                              end: range.end,
                              breakMinutes: isOff ? 0 : breakMinutes,
                              memo: memo,
                              extraAllowance: extraAllowance)
            context.insert(shift)
            shift.workplace = workplace
            shift.category = category
        }
        try? context.save()
        dismiss()
    }

    private func deleteShift() {
        if case .edit(let shift) = mode {
            context.delete(shift)
            try? context.save()
        }
        dismiss()
    }
}

#Preview {
    ShiftEditorView(mode: .new(Date()))
        .modelContainer(PreviewSupport.container)
}
