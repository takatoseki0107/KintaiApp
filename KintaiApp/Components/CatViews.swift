import SwiftUI
import UIKit

// アプリのマスコット：黒猫（SwiftUI のパスで描画）

/// 猫の頭（耳つき）
struct CatHeadShape: Shape {
    func path(in r: CGRect) -> Path {
        func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint {
            CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height)
        }
        var p = Path()
        p.move(to: pt(0.08, 0.55))
        p.addLine(to: pt(0.13, 0.07))
        p.addQuadCurve(to: pt(0.21, 0.04), control: pt(0.15, 0.0))
        p.addLine(to: pt(0.40, 0.25))
        p.addQuadCurve(to: pt(0.60, 0.25), control: pt(0.50, 0.20))
        p.addLine(to: pt(0.79, 0.04))
        p.addQuadCurve(to: pt(0.87, 0.07), control: pt(0.85, 0.0))
        p.addLine(to: pt(0.92, 0.55))
        p.addCurve(to: pt(0.50, 1.0), control1: pt(0.98, 0.86), control2: pt(0.78, 1.0))
        p.addCurve(to: pt(0.08, 0.55), control1: pt(0.22, 1.0), control2: pt(0.02, 0.86))
        p.closeSubpath()
        return p
    }
}

/// にっこり閉じた目（∩）
struct HappyEyeShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.maxY))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.maxY),
                       control: CGPoint(x: r.midX, y: r.minY - r.height * 0.7))
        return p
    }
}

/// ω の口
struct CatMouthShape: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX, y: r.minY))
        p.addQuadCurve(to: CGPoint(x: r.midX, y: r.minY),
                       control: CGPoint(x: r.minX + r.width * 0.25, y: r.minY + r.height * 1.8))
        p.addQuadCurve(to: CGPoint(x: r.maxX, y: r.minY),
                       control: CGPoint(x: r.minX + r.width * 0.75, y: r.minY + r.height * 1.8))
        return p
    }
}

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

/// 猫の顔
struct CatFaceView: View {
    var faceColor: Color = Palette.ink
    var featureColor: Color = .white

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let lineWidth = max(1.4, w * 0.035)
            ZStack {
                CatHeadShape().fill(faceColor)
                HappyEyeShape()
                    .stroke(featureColor, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .frame(width: w * 0.15, height: h * 0.07)
                    .position(x: w * 0.34, y: h * 0.58)
                HappyEyeShape()
                    .stroke(featureColor, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .frame(width: w * 0.15, height: h * 0.07)
                    .position(x: w * 0.66, y: h * 0.58)
                CatMouthShape()
                    .stroke(featureColor, style: StrokeStyle(lineWidth: lineWidth * 0.85, lineCap: .round))
                    .frame(width: w * 0.13, height: h * 0.05)
                    .position(x: w * 0.5, y: h * 0.71)
            }
        }
        .aspectRatio(1.25, contentMode: .fit)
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

/// 丸いアバター（プロフィール画像がなければ猫）
struct AvatarView: View {
    var imageData: Data?
    var size: CGFloat = 56

    var body: some View {
        Group {
            if let imageData, let image = UIImage(data: imageData) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    Palette.butter
                    CatFaceView()
                        .frame(width: size * 0.72)
                        .offset(y: size * 0.06)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.32, style: .continuous))
    }
}

#Preview {
    VStack(spacing: 24) {
        CatPeekView()
        RunningCatView().frame(width: 120)
        RunningCatView(isRunning: false).frame(width: 120)
        SittingCatView().frame(height: 80)
        AvatarView(imageData: nil, size: 64)
    }
    .padding()
    .background(Palette.ivory)
}
