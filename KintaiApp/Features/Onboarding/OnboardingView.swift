import SwiftUI

/// はじめて起動したときのようこそ画面
/// 1. ようこそ  2. できること
struct OnboardingView: View {
    /// 最後まで進んだ（またはスキップした）ときに呼ばれる
    var onFinish: () -> Void

    @State private var page = 0
    private let pageCount = 2

    var body: some View {
        VStack(spacing: 0) {
            // 右上の「スキップ」（最後のページでは出さない）
            HStack {
                Spacer()
                Button("スキップ", action: onFinish)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(Palette.subText)
                .opacity(page < pageCount - 1 ? 1 : 0)
                .disabled(page == pageCount - 1)
            }
            .padding(.horizontal, 24)
            .frame(height: 44)

            TabView(selection: $page) {
                welcomePage.tag(0)
                featuresPage.tag(1)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .animation(.snappy, value: page)

            pageDots
                .padding(.bottom, 18)

            bottomButtons
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
        }
        .foregroundStyle(Palette.ink)
        .background(Palette.ivory.ignoresSafeArea())
        .sensoryFeedback(.selection, trigger: page)
    }

    // MARK: - 1. ようこそ

    private var welcomePage: some View {
        VStack(spacing: 22) {
            Spacer(minLength: 0)
            ZStack {
                Circle()
                    .fill(Palette.butterPale)
                    .frame(width: 230, height: 230)
                SittingCatView()
                    .frame(height: 170)
                    .offset(y: 6)
            }
            VStack(spacing: 12) {
                VStack(spacing: 4) {
                    Text("にゃんきんへ")
                        .font(.system(size: 16, weight: .heavy, design: .rounded))
                        .foregroundStyle(Palette.subText)
                    Text("ようこそ！")
                        .font(.system(size: 30, weight: .black))
                }
                Text("出た日をカレンダーにつけるだけで\n次の給料日にいくらもらえるかが\nすぐわかる給料管理アプリです")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Palette.subText)
                    .multilineTextAlignment(.center)
                    .lineSpacing(5)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 28)
    }

    // MARK: - 2. できること

    private var featuresPage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack(alignment: .bottom) {
                    Text("このアプリで\nできること")
                        .font(.system(size: 26, weight: .black))
                        .lineSpacing(2)
                    Spacer()
                    RunningCatView()
                        .frame(height: 54)
                }
                .padding(.bottom, 4)

                featureRow(icon: "calendar",
                           title: "出た日をカレンダーにつける",
                           detail: "休みが不定期でも大丈夫。日勤・夜勤など、働いた日をタップして記録します。")
                featureRow(icon: "yensign.circle",
                           title: "給料の見込みがすぐわかる",
                           detail: "今月の勤務から、来月の給料日にもらえる額を自動で計算します。")
                featureRow(icon: "bell",
                           title: "給料日をお知らせ",
                           detail: "給料日を設定しておくと、当日に通知とお祝いでお知らせします。")
                featureRow(icon: "chart.bar",
                           title: "収入の分析と目標",
                           detail: "月ごとの内訳をグラフで確認。貯金の目標は猫がゴールへ走って応援します。")
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 8)
        }
        .scrollBounceBehavior(.basedOnSize)
    }

    private func featureRow(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .bold))
                .frame(width: 46, height: 46)
                .background(Circle().fill(Palette.butter))
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 15, weight: .heavy))
                Text(detail)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Palette.subText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .card(padding: 14)
    }

    // MARK: - ページの点とボタン

    private var pageDots: some View {
        HStack(spacing: 7) {
            ForEach(0..<pageCount, id: \.self) { index in
                Capsule()
                    .fill(index == page ? Palette.ink : Palette.gray.opacity(0.5))
                    .frame(width: index == page ? 22 : 7, height: 7)
            }
        }
        .animation(.snappy, value: page)
    }

    private var bottomButtons: some View {
        Button(page < pageCount - 1 ? "次へ" : "はじめる") {
            if page < pageCount - 1 {
                withAnimation(.snappy) { page += 1 }
            } else {
                onFinish()
            }
        }
        .buttonStyle(ButterButtonStyle())
    }
}

#Preview {
    OnboardingView(onFinish: {})
}
