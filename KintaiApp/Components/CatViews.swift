import SwiftUI

// アプリのマスコット：黒猫（Assets の画像を使う）

/// 三角形（吹き出しのしっぽに使う）
struct Triangle: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.minY))
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY))
        p.addLine(to: CGPoint(x: r.minX, y: r.maxY))
        p.closeSubpath()
        return p
    }
}

/// カードの上からひょっこり覗く猫（ホーム画面）。Assets の PeekCat を使う。
struct CatPeekView: View {
    var height: CGFloat = 84

    var body: some View {
        Image("PeekCat")
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .foregroundStyle(Palette.ink)
            .frame(width: height * PeekCatArt.aspect, height: height)
            .accessibilityHidden(true)
    }
}

/// 覗く猫の画像の情報
enum PeekCatArt {
    /// 画像の縦横比（229 × 164 px）
    static let aspect: CGFloat = 229.0 / 164.0
    /// 画像の上から何割の位置をカードの上端に合わせるか（体の下端）
    static let edgeRatio: CGFloat = 132.0 / 164.0
}

/// 走る黒猫（貯金目標の進捗バー）。
/// Assets の WalkingCat0〜8（9コマ）をパラパラ漫画のように順番に表示する。
/// isRunning が false のときは1コマ目で止まる。
struct RunningCatView: View {
    var isRunning: Bool = true
    /// 1コマの表示時間（秒）。元のGIFと同じ 0.08 秒
    var frameDuration: Double = 0.08

    var body: some View {
        TimelineView(.animation(minimumInterval: frameDuration, paused: !isRunning)) { context in
            let index = isRunning
                ? Int(context.date.timeIntervalSinceReferenceDate / frameDuration) % CatArt.frameCount
                : 0
            Image(CatArt.frameName(index))
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .foregroundStyle(Palette.ink)
        }
        .aspectRatio(CatArt.aspect, contentMode: .fit)
        .accessibilityHidden(true)
    }
}

/// 走る猫の画像の情報
enum CatArt {
    static let frameCount = 9

    static func frameName(_ index: Int) -> String {
        "WalkingCat\(index)"
    }

    /// 画像の縦横比（393 × 283 px）
    static let aspect: CGFloat = 393.0 / 283.0
    /// 画像の下端にある余白の割合（足を地面に合わせるため）
    static let bottomPadding: CGFloat = 8.0 / 283.0
}

/// 座っている黒猫（まだ貯金が0円のとき）
struct SittingCatView: View {
    var body: some View {
        Image("SittingCat")
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .foregroundStyle(Palette.ink)
            .aspectRatio(SittingCatArt.aspect, contentMode: .fit)
            .accessibilityHidden(true)
    }
}

/// 座っている猫の画像の情報
enum SittingCatArt {
    /// 画像の縦横比（407 × 450 px）
    static let aspect: CGFloat = 407.0 / 450.0
    /// 画像の下端にある余白の割合
    static let bottomPadding: CGFloat = 8.0 / 450.0
}

#Preview {
    VStack(spacing: 24) {
        CatPeekView()
        RunningCatView().frame(width: 120)
        RunningCatView(isRunning: false).frame(width: 120)
        SittingCatView().frame(height: 80)
    }
    .padding()
    .background(Palette.ivory)
}
