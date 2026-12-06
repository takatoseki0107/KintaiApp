import SwiftUI

/// テーマカラーの選択
struct ThemeSettingsView: View {
    @AppStorage(StorageKey.theme) private var theme: AppTheme = .black

    var body: some View {
        ScreenScaffold(title: "テーマカラー", showsBack: true) {
            SheetScroll(spacing: 14) {
                Text("アプリのメインカラーを選択")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Palette.subText)
                    .padding(.leading, 4)

                HStack(spacing: 12) {
                    ForEach(AppTheme.allCases) { option in
                        Button {
                            withAnimation(.snappy) { theme = option }
                        } label: {
                            VStack(spacing: 8) {
                                ThemeSwatch(theme: option, selected: theme == option)
                                VStack(spacing: 0) {
                                    Text(option.title)
                                        .font(.system(size: 12, weight: .heavy))
                                    if let note = option.note {
                                        Text(note)
                                            .font(.system(size: 10, weight: .semibold))
                                            .foregroundStyle(Palette.subText)
                                    }
                                }
                                .foregroundStyle(Palette.ink)
                            }
                        }
                        .buttonStyle(PressScaleStyle())
                    }
                }
                .card(padding: 16)
                .sensoryFeedback(.selection, trigger: theme)

                Text("ヘッダーの色が変わります。タブバーとカードの配色は共通です。")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Palette.subText)
                    .padding(.horizontal, 6)
            }
        }
    }
}

/// 波線入りのテーマ見本
struct ThemeSwatch: View {
    let theme: AppTheme
    let selected: Bool

    var body: some View {
        ZStack(alignment: .topTrailing) {
            ZStack(alignment: .bottom) {
                theme.headerBackground
                Palette.ivory
                    .frame(height: 44)
                    .clipShape(SheetShape(waveHeight: 14, bottomRadius: 0))
            }
            .frame(height: 78)
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(selected ? Palette.butterDeep : Palette.line, lineWidth: selected ? 3 : 1)
            )

            if selected {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(Palette.ink, Palette.butter)
                    .offset(x: 6, y: -6)
            }
        }
    }
}

/// このアプリについて
struct AboutView: View {
    var body: some View {
        ScreenScaffold(title: "このアプリについて", showsBack: true) {
            SheetScroll(spacing: 14) {
                VStack(spacing: 12) {
                    Text("にゃんきん")
                        .font(.system(size: 24, weight: .black, design: .rounded))
                    Text("出た日をつけるだけの給料ノート")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Palette.subText)
                    Text("バージョン \(AppInfo.version)")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Palette.subText)
                    Text("カレンダーに出た日をつけるだけで、次の給料日にいくら入るかがわかる給料管理アプリです。")
                        .font(.system(size: 13, weight: .medium))
                        .multilineTextAlignment(.center)
                        .padding(.top, 4)
                }
                .foregroundStyle(Palette.ink)
                .frame(maxWidth: .infinity)
                .card(padding: 22)

                VStack(alignment: .leading, spacing: 0) {
                    ValueRow(icon: "swift", title: "SwiftUI", value: "iOS 17+", showsChevron: false)
                    RowDivider()
                    ValueRow(icon: "cylinder.split.1x2", title: "SwiftData", value: "端末内に保存", showsChevron: false)
                    RowDivider()
                    ValueRow(icon: "chart.bar.xaxis", title: "Swift Charts", value: "収入の可視化", showsChevron: false)
                }
                .card(padding: 2)
            }
        }
    }
}
