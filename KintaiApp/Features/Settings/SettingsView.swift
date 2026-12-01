import SwiftUI
import SwiftData

struct SettingsView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Shift.start) private var shifts: [Shift]
    @Query(sort: \Workplace.sortOrder) private var workplaces: [Workplace]
    @AppStorage(StorageKey.profileName) private var profileName = ""
    @AppStorage(StorageKey.profileEmail) private var profileEmail = ""
    @AppStorage(StorageKey.profileImage) private var profileImage: Data?

    @State private var showBackupInfo = false
    @State private var confirmReset = false
    @State private var confirmRemoveSample = false
    @Environment(AppRouter.self) private var router

    private var hasSampleData: Bool { workplaces.contains(where: \.isSample) }

    var body: some View {
        NavigationStack {
            ScreenScaffold(title: "設定") {
                SheetScroll(spacing: 14) {
                    NavigationLink {
                        ProfileSettingsView()
                    } label: {
                        HStack(spacing: 14) {
                            AvatarView(imageData: profileImage, size: 58)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(profileName.isEmpty ? "ユーザー" : profileName)
                                    .font(.system(size: 18, weight: .heavy))
                                Text(profileEmail.isEmpty ? "タップしてプロフィールを登録" : profileEmail)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(Palette.subText)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.system(size: 14, weight: .bold))
                        }
                        .foregroundStyle(Palette.ink)
                        .card(padding: 16)
                    }

                    NavigationLink {
                        PaydaySettingsView()
                    } label: {
                        SettingsCardRow(icon: "yensign.circle", title: "給料日", subtitle: paydaySubtitle)
                    }

                    NavigationLink {
                        PayrollSettingsView()
                    } label: {
                        SettingsCardRow(icon: "banknote", title: "給与・計算の設定", subtitle: "日給・手当・交通費・賞与・税など")
                    }

                    NavigationLink {
                        ThemeSettingsView()
                    } label: {
                        SettingsCardRow(icon: "paintpalette", title: "テーマカラー") {
                            HStack(spacing: 8) {
                                ForEach(AppTheme.allCases) { theme in
                                    Circle()
                                        .fill(theme.swatch)
                                        .frame(width: 22, height: 22)
                                        .overlay(Circle().stroke(Palette.line, lineWidth: theme == .ivory ? 1.5 : 0))
                                }
                            }
                        }
                    }

                    appSettings
                }
                .buttonStyle(.plain)
            }
        }
        .alert("iCloud 同期", isPresented: $showBackupInfo) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("アカウント登録とクラウド同期は今後のアップデートで対応予定です。現在、データはこの iPhone の中に保存されています。")
        }
        .confirmationDialog("サンプルデータを消しますか？", isPresented: $confirmRemoveSample, titleVisibility: .visible) {
            Button("サンプルデータを消す", role: .destructive) {
                DemoData.remove(from: context)
            }
        } message: {
            Text("「\(DemoData.workplaceName)」とその勤務、サンプルの貯金目標を消します。自分で入れたデータはそのまま残ります。")
        }
        .confirmationDialog("すべてのデータを初期化しますか？", isPresented: $confirmReset, titleVisibility: .visible) {
            Button("初期化する", role: .destructive, action: resetAll)
        } message: {
            Text("勤務先・勤務の記録・目標・賞与がすべて削除されます。この操作は取り消せません。")
        }
    }

    private var paydaySubtitle: String {
        guard let first = workplaces.first else { return "勤務先ごとに設定" }
        let text = "\(first.name)：\(PaydayService.label(day: first.payday))"
        return workplaces.count > 1 ? text + " ほか" : text
    }

    private var appSettings: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 12) {
                Image(systemName: "gearshape")
                    .font(.system(size: 22))
                    .frame(width: 30)
                Text("アプリ設定")
                    .font(.system(size: 16, weight: .heavy))
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 6)

            Button { showBackupInfo = true } label: {
                ValueRow(icon: "icloud", title: "データのバックアップ", value: "iCloudと同期")
            }
            RowDivider()
            ShareLink(item: CSVDocument(text: CSVExporter.makeCSV(shifts: shifts),
                                        fileName: "勤怠データ_\(JPDate.format(Date(), "yyyyMMdd")).csv"),
                      preview: SharePreview("勤怠データ（CSV）")) {
                ValueRow(icon: "square.and.arrow.down", title: "データの書き出し（CSV）")
            }
            RowDivider()
            if hasSampleData {
                Button { confirmRemoveSample = true } label: {
                    ValueRow(icon: "sparkles", title: "サンプルデータを消す", value: "表示中")
                }
            } else {
                Button {
                    DemoData.insert(into: context)
                    // 入れたらホームで見てもらう
                    router.open(.home)
                } label: {
                    ValueRow(icon: "sparkles", title: "サンプルデータで試す")
                }
            }
            RowDivider()
            Button { confirmReset = true } label: {
                ValueRow(icon: "arrow.triangle.2.circlepath", title: "データの初期化")
            }
            RowDivider()
            NavigationLink {
                AboutView()
            } label: {
                ValueRow(icon: "info.circle", title: "このアプリについて", value: "v\(AppInfo.version)")
            }
        }
        .foregroundStyle(Palette.ink)
        .card(padding: 2)
    }

    private func resetAll() {
        deleteAll(Shift.self)
        deleteAll(Bonus.self)
        deleteAll(SavingGoal.self)
        deleteAll(ShiftCategory.self)
        deleteAll(Workplace.self)
        try? context.save()
    }

    private func deleteAll<T: PersistentModel>(_ type: T.Type) {
        let items = (try? context.fetch(FetchDescriptor<T>())) ?? []
        for item in items { context.delete(item) }
    }
}

enum AppInfo {
    static var version: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }
}

#Preview {
    SettingsView()
        .environment(AppRouter())
        .modelContainer(PreviewSupport.container)
}
