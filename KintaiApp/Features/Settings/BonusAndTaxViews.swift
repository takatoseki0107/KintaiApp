import SwiftUI
import SwiftData

/// 賞与の一覧
struct BonusListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Bonus.date, order: .reverse) private var bonuses: [Bonus]
    @State private var editing: BonusEditorTarget?

    enum BonusEditorTarget: Identifiable {
        case new
        case edit(Bonus)
        var id: String {
            switch self {
            case .new: return "new"
            case .edit(let bonus): return "edit-\(bonus.persistentModelID.hashValue)"
            }
        }
    }

    var body: some View {
        ScreenScaffold(title: "賞与の設定", showsBack: true) {
            Button {
                editing = .new
            } label: {
                Image(systemName: "plus")
            }
            .buttonStyle(.plain)
        } content: {
            List {
                if bonuses.isEmpty {
                    Text("賞与はまだ登録されていません。右上の＋から追加できます。")
                        .font(.footnote)
                        .foregroundStyle(Palette.subText)
                }
                ForEach(bonuses) { bonus in
                    Button {
                        editing = .edit(bonus)
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(JPDate.format(bonus.date, "yyyy年M月d日"))
                                    .fontWeight(.bold)
                                Text([bonus.workplace?.name, bonus.memo.isEmpty ? nil : bonus.memo]
                                        .compactMap { $0 }
                                        .joined(separator: "・"))
                                    .font(.caption)
                                    .foregroundStyle(Palette.subText)
                            }
                            Spacer()
                            Text(bonus.amount.yen)
                                .fontWeight(.heavy)
                                .monospacedDigit()
                        }
                        .foregroundStyle(Palette.ink)
                    }
                }
                .onDelete { offsets in
                    for index in offsets { context.delete(bonuses[index]) }
                    try? context.save()
                }
            }
            .ivoryForm()
            .contentMargins(.top, 20, for: .scrollContent)
        }
        .sheet(item: $editing) { target in
            switch target {
            case .new: BonusEditorView(bonus: nil)
            case .edit(let bonus): BonusEditorView(bonus: bonus)
            }
        }
    }
}

struct BonusEditorView: View {
    let bonus: Bonus?
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \Workplace.sortOrder) private var workplaces: [Workplace]

    @State private var date: Date
    @State private var amount: Int
    @State private var memo: String
    @State private var workplace: Workplace?

    init(bonus: Bonus?) {
        self.bonus = bonus
        _date = State(initialValue: bonus?.date ?? Date())
        _amount = State(initialValue: bonus?.amount ?? 100_000)
        _memo = State(initialValue: bonus?.memo ?? "")
        _workplace = State(initialValue: bonus?.workplace)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("勤務先", selection: $workplace) {
                        ForEach(workplaces) { wp in
                            Text(wp.name).tag(Optional(wp))
                        }
                    }
                    DatePicker("支給日", selection: $date, displayedComponents: .date)
                        .environment(\.locale, JPDate.locale)
                    YenField(title: "金額（額面）", value: $amount)
                    TextField("メモ（例：夏季賞与）", text: $memo)
                }
                if let bonus {
                    Section {
                        Button("削除", role: .destructive) {
                            context.delete(bonus)
                            try? context.save()
                            dismiss()
                        }
                    }
                }
            }
            .ivoryForm()
            .navigationTitle(bonus == nil ? "賞与を追加" : "賞与を編集")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .fontWeight(.bold)
                        .disabled(amount <= 0)
                }
            }
            .onAppear {
                if workplace == nil { workplace = workplaces.first }
            }
        }
    }

    private func save() {
        let target = bonus ?? Bonus(date: date, amount: amount)
        if bonus == nil { context.insert(target) }
        target.date = date
        target.amount = amount
        target.memo = memo
        target.workplace = workplace
        try? context.save()
        dismiss()
    }
}

/// 税・控除（手取り概算）
struct TaxSettingsView: View {
    @AppStorage(StorageKey.deductionRate) private var deductionRate = 0.2
    @AppStorage(StorageKey.monthlyIncomeGoal) private var monthlyGoal = 0

    /// 例に使う額面（月収目標が未設定なら30万円）
    private var exampleGross: Int { monthlyGoal > 0 ? monthlyGoal : 300_000 }

    var body: some View {
        ScreenScaffold(title: "税・控除の設定", showsBack: true) {
            SheetScroll(spacing: 14) {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("控除率（住民税・社会保険など）")
                            .font(.system(size: 14, weight: .heavy))
                        Spacer()
                        Text("\(Int((deductionRate * 100).rounded()))%")
                            .font(.system(size: 20, weight: .black))
                            .monospacedDigit()
                    }
                    Slider(value: $deductionRate, in: 0...0.4, step: 0.01)
                        .tint(Palette.butterDeep)
                    RowDivider().padding(.horizontal, -14)
                    HStack {
                        Text("例：額面 \(exampleGross.yen) の手取り")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Palette.subText)
                        Spacer()
                        Text(Int(Double(exampleGross) * (1 - deductionRate)).yen)
                            .font(.system(size: 15, weight: .heavy))
                            .monospacedDigit()
                    }
                }
                .foregroundStyle(Palette.ink)
                .card(padding: 18)

                Text("手取り額は控除率による概算です。正確な税額・社会保険料の計算は今後のアップデートで対応予定です。")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Palette.subText)
                    .padding(.horizontal, 6)
            }
        }
    }
}
