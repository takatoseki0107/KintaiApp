import SwiftUI
import UIKit
import SwiftData
import PhotosUI

/// 目標の追加・編集
struct GoalEditorView: View {
    let goal: SavingGoal?

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var name: String
    @State private var targetAmount: Int
    @State private var savedAmount: Int
    @State private var hasDeadline: Bool
    @State private var deadline: Date
    @State private var monthlyTarget: Int
    @State private var memo: String
    @State private var symbolName: String
    @State private var imageData: Data?
    @State private var photoItem: PhotosPickerItem?
    @State private var confirmDelete = false

    static let symbols = ["motorcycle", "car.fill", "airplane", "laptopcomputer", "camera.fill",
                          "gamecontroller.fill", "house.fill", "gift.fill", "bag.fill", "graduationcap.fill"]

    init(goal: SavingGoal?) {
        self.goal = goal
        _name = State(initialValue: goal?.name ?? "")
        _targetAmount = State(initialValue: goal?.targetAmount ?? 100_000)
        _savedAmount = State(initialValue: goal?.savedAmount ?? 0)
        _hasDeadline = State(initialValue: goal?.deadline != nil)
        _deadline = State(initialValue: goal?.deadline ?? JPDate.addMonths(6, to: JPDate.startOfMonth(Date())))
        _monthlyTarget = State(initialValue: goal?.monthlyTarget ?? 0)
        _memo = State(initialValue: goal?.memo ?? "")
        _symbolName = State(initialValue: goal?.symbolName ?? "gift.fill")
        _imageData = State(initialValue: goal?.imageData)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    HStack(spacing: 16) {
                        preview
                        VStack(alignment: .leading, spacing: 8) {
                            PhotosPicker(selection: $photoItem, matching: .images) {
                                Label("写真を選ぶ", systemImage: "photo")
                            }
                            if imageData != nil {
                                Button("写真を外す", role: .destructive) { imageData = nil }
                                    .font(.footnote)
                            }
                        }
                    }
                    ScrollView(.horizontal) {
                        HStack(spacing: 10) {
                            ForEach(Self.symbols, id: \.self) { symbol in
                                Button {
                                    symbolName = symbol
                                } label: {
                                    Image(systemName: symbol)
                                        .font(.system(size: 18))
                                        .frame(width: 42, height: 42)
                                        .background(Circle().fill(symbolName == symbol ? Palette.butter : Palette.chip))
                                        .foregroundStyle(Palette.ink)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .scrollIndicators(.hidden)
                } header: {
                    Text("アイコン・写真")
                }

                Section("目標") {
                    TextField("目標名（例：バイク購入）", text: $name)
                    YenField(title: "目標金額", value: $targetAmount)
                    YenField(title: "現在の貯金額", value: $savedAmount)
                }

                Section {
                    Toggle("期限を設定", isOn: $hasDeadline.animation())
                    if hasDeadline {
                        DatePicker("期限", selection: $deadline, displayedComponents: .date)
                            .environment(\.locale, JPDate.locale)
                    }
                    YenField(title: "毎月の積立目標", value: $monthlyTarget)
                    if hasDeadline {
                        Button("期限から毎月の目標を計算") {
                            let months = JPDate.monthsUntil(deadline)
                            let remaining = max(0, targetAmount - savedAmount)
                            monthlyTarget = Int((Double(remaining) / Double(months)).rounded(.up))
                        }
                    }
                } header: {
                    Text("期限と積立")
                } footer: {
                    Text("貯金額は手動で記録します（銀行口座との連携は行いません）。")
                }

                Section("メモ") {
                    TextField("メモ（任意）", text: $memo, axis: .vertical)
                        .lineLimit(1...4)
                }

                if goal != nil {
                    Section {
                        Button("この目標を削除", role: .destructive) { confirmDelete = true }
                    }
                }
            }
            .ivoryForm()
            .navigationTitle(goal == nil ? "新しい目標" : "目標を編集")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .fontWeight(.bold)
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || targetAmount <= 0)
                }
            }
            .confirmationDialog("この目標を削除しますか？", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("削除", role: .destructive) {
                    if let goal { context.delete(goal) }
                    try? context.save()
                    dismiss()
                }
            }
            .onChange(of: photoItem) { _, item in
                guard let item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self) {
                        imageData = ImageResizer.jpeg(from: data, maxSide: 800)
                    }
                }
            }
        }
    }

    private var preview: some View {
        Group {
            if let imageData, let image = UIImage(data: imageData) {
                Image(uiImage: image).resizable().scaledToFill()
            } else {
                ZStack {
                    LinearGradient(colors: [Palette.butterPale, Palette.butter],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                    Image(systemName: symbolName)
                        .font(.system(size: 28, weight: .semibold))
                        .foregroundStyle(Palette.ink)
                }
            }
        }
        .frame(width: 72, height: 72)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func save() {
        let target = goal ?? SavingGoal(name: name, targetAmount: targetAmount)
        if goal == nil { context.insert(target) }
        target.name = name.trimmingCharacters(in: .whitespaces)
        target.targetAmount = targetAmount
        target.savedAmount = max(0, savedAmount)
        target.deadline = hasDeadline ? deadline : nil
        target.monthlyTarget = monthlyTarget
        target.memo = memo
        target.symbolName = symbolName
        target.imageData = imageData
        try? context.save()
        dismiss()
    }
}

/// 貯金の入金・出金を記録
struct DepositSheet: View {
    @Bindable var goal: SavingGoal
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var amount = 10_000
    @State private var isWithdrawal = false
    @State private var celebrate = 0

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("種類", selection: $isWithdrawal) {
                        Text("貯金する").tag(false)
                        Text("取り崩す").tag(true)
                    }
                    .pickerStyle(.segmented)
                    YenField(title: "金額", value: $amount)
                } footer: {
                    Text("現在 \(goal.savedAmount.yen) ／ 目標 \(goal.targetAmount.yen)")
                }
                Section {
                    HStack(spacing: 8) {
                        ForEach([5_000, 10_000, 30_000, 50_000], id: \.self) { value in
                            Button(value.yen) { amount = value }
                                .buttonStyle(.bordered)
                                .font(.caption.bold())
                        }
                    }
                }
            }
            .ivoryForm()
            .navigationTitle("貯金を記録")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("記録") { record() }
                        .fontWeight(.bold)
                        .disabled(amount <= 0)
                }
            }
            .sensoryFeedback(.success, trigger: celebrate)
        }
    }

    private func record() {
        let wasAchieved = goal.isAchieved
        let delta = isWithdrawal ? -amount : amount
        withAnimation {
            goal.savedAmount = max(0, goal.savedAmount + delta)
        }
        try? context.save()
        if !wasAchieved && goal.isAchieved { celebrate += 1 }
        dismiss()
    }
}

/// 写真を縮小して JPEG にする
enum ImageResizer {
    static func jpeg(from data: Data, maxSide: CGFloat) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let scale = min(1, maxSide / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: size)
        let resized = renderer.image { _ in image.draw(in: CGRect(origin: .zero, size: size)) }
        return resized.jpegData(compressionQuality: 0.82)
    }
}
