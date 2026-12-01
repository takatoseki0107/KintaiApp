import SwiftUI
import SwiftData

/// 勤務先を新しく登録する画面（名前・給与形態・区分ごとの単価・給料日）
struct WorkplaceSetupView: View {
    /// 登録できたときに呼ばれる（記録画面ではそのまま選ぶ）
    var onCreated: (Workplace) -> Void = { _ in }

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Workplace.sortOrder) private var workplaces: [Workplace]

    @State private var name = ""
    @State private var payType: PayType = .daily
    @State private var dayPay = 0
    @State private var nightPay = 0
    @State private var holidayPay = 0
    @State private var monthlySalary = 0
    @State private var payday = 25
    @FocusState private var nameFocused: Bool

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var unitLabel: String { payType == .hourly ? "時給" : "日給" }

    private var canSave: Bool {
        guard !trimmedName.isEmpty else { return false }
        return payType == .monthly ? monthlySalary > 0 : (dayPay + nightPay + holidayPay) > 0
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("例：〇〇倉庫", text: $name)
                        .focused($nameFocused)
                } header: {
                    Text("勤務先の名前")
                }

                Section {
                    Picker("給与形態", selection: $payType) {
                        ForEach(PayType.allCases) { type in
                            Text(type.label).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)

                    if payType == .monthly {
                        YenField(title: "月給", value: $monthlySalary)
                    } else {
                        YenField(title: "日勤の\(unitLabel)", value: $dayPay)
                        YenField(title: "夜勤の\(unitLabel)", value: $nightPay)
                        YenField(title: "休日出勤の\(unitLabel)", value: $holidayPay)
                    }
                } header: {
                    Text("給与")
                } footer: {
                    Text(payType == .monthly
                         ? "出勤した日をカレンダーに記録できます。"
                         : "使わない区分は 0 のままで大丈夫です（その区分は作られません）。時間や手当はあとから設定で変えられます。")
                }

                Section("給料日") {
                    Picker("給料日", selection: $payday) {
                        Text("月末").tag(0)
                        ForEach(1...31, id: \.self) { day in
                            Text("\(day)日").tag(day)
                        }
                    }
                }
            }
            .ivoryForm()
            .navigationTitle("勤務先を登録")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("登録") { save() }
                        .fontWeight(.bold)
                        .disabled(!canSave)
                }
            }
            .onAppear { nameFocused = true }
        }
    }

    private func save() {
        let order = (workplaces.map(\.sortOrder).max() ?? -1) + 1
        let workplace = WorkplaceFactory.create(name: trimmedName,
                                                payType: payType,
                                                dayPay: dayPay,
                                                nightPay: nightPay,
                                                holidayPay: holidayPay,
                                                monthlySalary: monthlySalary,
                                                payday: payday,
                                                sortOrder: order,
                                                in: context)
        try? context.save()
        onCreated(workplace)
        dismiss()
    }
}

/// 勤務先と勤務区分を作る
@MainActor
enum WorkplaceFactory {
    @discardableResult
    static func create(name: String,
                       payType: PayType,
                       dayPay: Int,
                       nightPay: Int,
                       holidayPay: Int,
                       monthlySalary: Int,
                       payday: Int,
                       sortOrder: Int,
                       in context: ModelContext) -> Workplace {
        let workplace = Workplace(name: name, payType: payType, sortOrder: sortOrder)
        workplace.monthlySalary = payType == .monthly ? monthlySalary : 0
        workplace.payday = payday
        workplace.transportMode = .disabled
        context.insert(workplace)

        // (名前, 種類, 単価, 開始, 終了, 休憩)  ※時刻は 0時からの分。休憩はなしで始める
        var defs: [(String, ShiftKind, Int, Int, Int, Int)] = []
        if payType == .monthly {
            defs.append(("出勤", .day, 0, 9 * 60, 18 * 60, 0))
        } else {
            if dayPay > 0 { defs.append(("日勤", .day, dayPay, 9 * 60, 18 * 60, 0)) }
            if nightPay > 0 { defs.append(("夜勤", .night, nightPay, 22 * 60, 6 * 60, 0)) }
            if holidayPay > 0 { defs.append(("休日出勤", .holiday, holidayPay, 9 * 60, 18 * 60, 0)) }
        }
        defs.append(("休み", .off, 0, 0, 0, 0))

        for (index, def) in defs.enumerated() {
            let category = ShiftCategory(name: def.0, kind: def.1, unitPay: def.2,
                                         defaultStartMinutes: def.3, defaultEndMinutes: def.4,
                                         defaultBreakMinutes: def.5, sortOrder: index)
            context.insert(category)
            category.workplace = workplace
        }
        return workplace
    }
}

#Preview {
    WorkplaceSetupView()
        .modelContainer(PreviewSupport.container)
}
