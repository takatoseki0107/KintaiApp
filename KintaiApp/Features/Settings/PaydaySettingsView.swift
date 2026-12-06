import SwiftUI
import SwiftData

/// 給料日の設定（勤務先ごと）
struct PaydaySettingsView: View {
    @Query(sort: \Workplace.sortOrder) private var workplaces: [Workplace]
    @AppStorage(StorageKey.paydayNotification) private var notifyOnPayday = false
    @State private var notificationDenied = false

    var body: some View {
        ScreenScaffold(title: "給料日", showsBack: true) {
            Form {
                Section {
                    Toggle("給料日に通知する", isOn: $notifyOnPayday)
                        .tint(Palette.butterDeep)
                } footer: {
                    Text(notificationDenied
                         ? "通知が許可されていません。iPhoneの「設定」アプリ → 通知 → にゃんきん から許可してください。"
                         : "給料日の朝\(PaydayNotifier.hour)時に「今日は給料日！」とお知らせします。")
                }

                if workplaces.isEmpty {
                    Section {
                        Text("勤務先を登録すると、給料日を設定できます。")
                            .foregroundStyle(Palette.subText)
                    }
                }
                ForEach(workplaces) { workplace in
                    PaydayRow(workplace: workplace)
                }
                Section {
                } footer: {
                    Text("給料日になると、ホーム画面でお知らせします。その月にない日（31日など）は月末として扱います。")
                }
            }
            .ivoryForm()
            .contentMargins(.top, 20, for: .scrollContent)
        }
        .onChange(of: notifyOnPayday) { _, isOn in
            Task {
                if isOn {
                    let granted = await PaydayNotifier.requestAuthorization()
                    notificationDenied = !granted
                    if !granted { notifyOnPayday = false }
                }
                PaydayNotifier.reschedule(workplaces: workplaces, enabled: notifyOnPayday)
            }
        }
        .onChange(of: workplaces.map(\.payday)) { _, _ in
            PaydayNotifier.reschedule(workplaces: workplaces, enabled: notifyOnPayday)
        }
    }
}

private struct PaydayRow: View {
    @Bindable var workplace: Workplace
    @Environment(\.modelContext) private var context

    var body: some View {
        Section(workplace.name) {
            Picker("給料日", selection: $workplace.payday) {
                Text("月末").tag(0)
                ForEach(1...31, id: \.self) { day in
                    Text("\(day)日").tag(day)
                }
            }
            let next = PaydayService.nextPayday(day: workplace.payday, from: Date())
            let days = PaydayService.daysUntil(next, from: Date())
            LabeledContent("次の給料日") {
                Text(days == 0 ? "今日！" : "\(JPDate.monthDayWeek(next))・あと\(days)日")
                    .foregroundStyle(days == 0 ? Palette.ink : Palette.subText)
                    .fontWeight(days == 0 ? .heavy : .regular)
            }
        }
        .onChange(of: workplace.payday) { _, _ in try? context.save() }
    }
}

#Preview {
    NavigationStack { PaydaySettingsView() }
        .modelContainer(PreviewSupport.container)
}
