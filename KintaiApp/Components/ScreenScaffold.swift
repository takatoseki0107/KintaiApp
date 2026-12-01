import SwiftUI

/// 上部が波線、下部が角丸のアイボリーのシート
struct SheetShape: Shape {
    var waveHeight: CGFloat = 28
    var bottomRadius: CGFloat = 30

    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width
        let a = waveHeight
        let top = rect.minY

        p.move(to: CGPoint(x: rect.minX, y: top + a * 0.85))
        p.addCurve(to: CGPoint(x: rect.minX + w * 0.46, y: top + a * 0.55),
                   control1: CGPoint(x: rect.minX + w * 0.14, y: top + a * 0.05),
                   control2: CGPoint(x: rect.minX + w * 0.30, y: top + a * 1.0))
        p.addCurve(to: CGPoint(x: rect.maxX, y: top),
                   control1: CGPoint(x: rect.minX + w * 0.64, y: top + a * 0.05),
                   control2: CGPoint(x: rect.minX + w * 0.84, y: top + a * 0.95))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - bottomRadius))
        p.addQuadCurve(to: CGPoint(x: rect.maxX - bottomRadius, y: rect.maxY),
                       control: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX + bottomRadius, y: rect.maxY))
        p.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.maxY - bottomRadius),
                       control: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

/// 全画面共通のレイアウト：黒いヘッダー＋波線のアイボリーシート
struct ScreenScaffold<Trailing: View, Content: View>: View {
    private let title: String
    private let showsBack: Bool
    private let trailing: Trailing
    private let content: Content

    @AppStorage(StorageKey.theme) private var theme: AppTheme = .black
    @Environment(\.dismiss) private var dismiss

    init(title: String,
         showsBack: Bool = false,
         @ViewBuilder trailing: () -> Trailing,
         @ViewBuilder content: () -> Content) {
        self.title = title
        self.showsBack = showsBack
        self.trailing = trailing()
        self.content = content()
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                if showsBack {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 17, weight: .bold))
                            .frame(width: 36, height: 36)
                            .background(Circle().fill(theme.headerForeground.opacity(0.14)))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("戻る")
                }
                Text(title)
                    .font(.system(size: showsBack ? 22 : 27, weight: .heavy))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 8)
                trailing
                    .font(.system(size: 21, weight: .semibold))
            }
            .foregroundStyle(theme.headerForeground)
            .padding(.horizontal, 22)
            .padding(.top, 8)
            .padding(.bottom, 16)

            content
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .background(Palette.ivory)
                .clipShape(SheetShape())
        }
        .background {
            VStack(spacing: 0) {
                theme.headerBackground.frame(height: 280)
                Palette.ink
            }
            .ignoresSafeArea()
        }
        .toolbar(.hidden, for: .navigationBar)
    }
}

extension ScreenScaffold where Trailing == EmptyView {
    init(title: String, showsBack: Bool = false, @ViewBuilder content: () -> Content) {
        self.init(title: title, showsBack: showsBack, trailing: { EmptyView() }, content: content)
    }
}

/// シート内のスクロール領域（波線とタブバーの分の余白つき）
struct SheetScroll<Content: View>: View {
    var spacing: CGFloat = 16
    var topPadding: CGFloat = 34
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: spacing) {
                content
            }
            .padding(.horizontal, 16)
            .padding(.top, topPadding)
            .padding(.bottom, 44)
        }
        .scrollIndicators(.hidden)
    }
}
