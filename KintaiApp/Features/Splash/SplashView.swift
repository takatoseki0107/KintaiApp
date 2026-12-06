import SwiftUI

/// 起動したときに一瞬だけ出るタイトル画面
/// 黒の背景に「にゃんきん」がふわっと浮かび、「に」の上に猫耳がぴょこっと生える。
/// 1.6秒たつか、タップすると onFinish が呼ばれてホームへ切り替わる。
struct SplashView: View {
    var onFinish: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showsName = false
    @State private var showsEars = false
    @State private var showsTagline = false
    @State private var didFinish = false

    var body: some View {
        ZStack {
            Palette.ink.ignoresSafeArea()

            VStack(spacing: 14) {
                logo
                    .opacity(showsName ? 1 : 0)
                    .offset(y: showsName ? 0 : 10)

                Text("出た日をつけるだけの給料ノート")
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .tracking(0.8)
                    .foregroundStyle(Color(hex: 0xCFC8B8))
                    .opacity(showsTagline ? 1 : 0)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: finish)
        .statusBarHidden()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("にゃんきん。出た日をつけるだけの給料ノート")
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("タップするとホームに進みます")
        .task { await play() }
    }

    /// 「にゃんきん」のロゴ（「に」の上に猫耳）
    private var logo: some View {
        HStack(alignment: .lastTextBaseline, spacing: 0) {
            Text("に")
                .overlay(alignment: .topLeading) {
                    CatEarsShape()
                        .fill(Palette.butter)
                        .frame(width: 44, height: 22)
                        .scaleEffect(x: 1, y: showsEars ? 1 : 0.2, anchor: .bottom)
                        .opacity(showsEars ? 1 : 0)
                        .offset(x: 8, y: -20)
                }
            Text("ゃんきん")
        }
        .font(.system(size: 58, weight: .black, design: .rounded))
        .tracking(2.3)
        .foregroundStyle(Palette.butter)
    }

    private func play() async {
        if reduceMotion {
            // 動きを減らす設定の人には、動かさずにそのまま見せる
            showsName = true
            showsEars = true
            showsTagline = true
            try? await Task.sleep(for: .seconds(1.2))
            finish()
            return
        }

        withAnimation(.easeOut(duration: 0.5)) { showsName = true }
        try? await Task.sleep(for: .seconds(0.35))
        withAnimation(.spring(response: 0.32, dampingFraction: 0.5)) { showsEars = true }
        try? await Task.sleep(for: .seconds(0.1))
        withAnimation(.easeOut(duration: 0.4)) { showsTagline = true }
        try? await Task.sleep(for: .seconds(1.15))
        finish()
    }

    /// 2回呼ばれても（タップと時間切れが重なっても）1回だけ進む
    private func finish() {
        guard !didFinish else { return }
        didFinish = true
        onFinish()
    }
}

/// 猫耳2つ（44×22 の枠いっぱいに描く）
struct CatEarsShape: Shape {
    func path(in rect: CGRect) -> Path {
        let sx = rect.width / 44
        let sy = rect.height / 22
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: rect.minX + x * sx, y: rect.minY + y * sy)
        }
        var path = Path()
        // 左の耳
        path.move(to: p(3, 21))
        path.addLine(to: p(8, 3))
        path.addQuadCurve(to: p(11, 3), control: p(9, 1))
        path.addLine(to: p(19, 13))
        path.closeSubpath()
        // 右の耳
        path.move(to: p(41, 21))
        path.addLine(to: p(36, 3))
        path.addQuadCurve(to: p(33, 3), control: p(35, 1))
        path.addLine(to: p(25, 13))
        path.closeSubpath()
        return path
    }
}

#Preview {
    SplashView(onFinish: {})
}
