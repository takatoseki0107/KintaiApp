import SwiftUI

/// はじめて起動したときのようこそ画面
/// 1. ようこそ  2. できること  3. プロフィール登録（任意）
struct OnboardingView: View {
    /// 最後まで進んだ（またはスキップした）ときに呼ばれる
    var onFinish: () -> Void

    @AppStorage(StorageKey.profileName) private var profileName = ""
    @AppStorage(StorageKey.profileEmail) private var profileEmail = ""

    @State private var page = 0
    @State private var nameInput = ""
    @State private var emailInput = ""
    @FocusState private var focusedField: Field?

    private enum Field { case name, email }
    private let pageCount = 3

    var body: some View {
        VStack(spacing: 0) {
            // 右上の「スキップ」（最後のページでは出さない）
            HStack {
                Spacer()
                Button("スキップ") {
                    withAnimation(.snappy) { page = pageCount - 1 }
                }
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
                profilePage.tag(2)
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
        .onAppear {
            nameInput = profileName
            emailInput = profileEmail
        }
        .onChange(of: page) { _, _ in focusedField = nil }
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
                Text("ようこそ！")
                    .font(.system(size: 30, weight: .black))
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

    // MARK: - 3. プロフィール

    private var profilePage: some View {
        ScrollView {
            VStack(spacing: 20) {
                AvatarView(imageData: nil, size: 84)
                    .padding(.top, 10)

                VStack(spacing: 8) {
                    Text("プロフィールを登録してね")
                        .font(.system(size: 22, weight: .black))
                    Text("登録しなくても使えます。\nあとから「設定」でいつでも変更できます。")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Palette.subText)
                        .multilineTextAlignment(.center)
                        .lineSpacing(3)
                }

                VStack(alignment: .leading, spacing: 14) {
                    inputField(title: "名前", placeholder: "例：たかと", text: $nameInput, field: .name)
                        .textContentType(.nickname)
                        .submitLabel(.next)
                        .onSubmit { focusedField = .email }
                    inputField(title: "メールアドレス", placeholder: "mail@example.com", text: $emailInput, field: .email)
                        .textContentType(.emailAddress)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                        .onSubmit { focusedField = nil }
                    if !isEmailValid {
                        Text("メールアドレスの形が正しくないようです")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Palette.danger)
                    }
                }
                .card(padding: 16)
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 8)
        }
        .scrollDismissesKeyboard(.interactively)
        .scrollBounceBehavior(.basedOnSize)
    }

    private func inputField(title: String, placeholder: String, text: Binding<String>, field: Field) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Text(title)
                    .font(.system(size: 12, weight: .heavy))
                Text("任意")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Palette.subText)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(Palette.chip))
            }
            TextField(placeholder, text: text)
                .font(.system(size: 16, weight: .semibold))
                .focused($focusedField, equals: field)
                .padding(.horizontal, 14)
                .frame(height: 48)
                .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Palette.ivory))
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(focusedField == field ? Palette.butterDeep : Palette.line, lineWidth: 1.5)
                )
        }
    }

    /// 空欄か、@ と . を含んでいればOK（ゆるいチェック）
    private var isEmailValid: Bool {
        let email = emailInput.trimmingCharacters(in: .whitespacesAndNewlines)
        if email.isEmpty { return true }
        guard let at = email.firstIndex(of: "@") else { return false }
        let local = email[..<at]
        let domain = email[email.index(after: at)...]
        return !local.isEmpty && domain.contains(".") && !domain.hasPrefix(".") && !domain.hasSuffix(".")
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

    @ViewBuilder
    private var bottomButtons: some View {
        if page < pageCount - 1 {
            Button("次へ") {
                withAnimation(.snappy) { page += 1 }
            }
            .buttonStyle(ButterButtonStyle())
            // 最後のページとボタンの高さをそろえる
            .padding(.bottom, 44 + 10)
        } else {
            VStack(spacing: 10) {
                Button("登録してはじめる") {
                    profileName = nameInput.trimmingCharacters(in: .whitespacesAndNewlines)
                    profileEmail = emailInput.trimmingCharacters(in: .whitespacesAndNewlines)
                    finish()
                }
                .buttonStyle(ButterButtonStyle())
                .disabled(!canRegister)
                .opacity(canRegister ? 1 : 0.5)

                Button("登録せずにはじめる") {
                    finish()
                }
                .buttonStyle(OutlineButtonStyle())
            }
        }
    }

    /// 何か入力されていて、メールの形もおかしくない
    private var canRegister: Bool {
        let hasInput = !nameInput.trimmingCharacters(in: .whitespaces).isEmpty
            || !emailInput.trimmingCharacters(in: .whitespaces).isEmpty
        return hasInput && isEmailValid
    }

    private func finish() {
        focusedField = nil
        onFinish()
    }
}

#Preview {
    OnboardingView(onFinish: {})
}
