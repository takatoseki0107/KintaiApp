import SwiftUI

/// 給料日当日のお祝いカード
struct PaydayBanner: View {
    /// 今日が給料日の勤務先
    let workplaceNames: [String]
    /// 今日支払われる分の勤務月（翌月払いなので先月）
    let workMonth: Date
    /// その月の額面（目安）
    let gross: Int
    @State private var appeared = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // 見出し ＋ 猫
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 5) {
                    Text("今日は給料日！")
                        .font(.system(size: 24, weight: .black))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    if !workplaceNames.isEmpty {
                        Text("\(workplaceNames.joined(separator: "・"))の給料日です")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Palette.ink.opacity(0.7))
                            .lineLimit(1)
                    }
                }
                Spacer(minLength: 0)
                ZStack(alignment: .topLeading) {
                    SittingCatView()
                        .frame(height: 66)
                    // 猫のそばで跳ねる小判
                    Image(systemName: "yensign")
                        .font(.system(size: 13, weight: .black))
                        .foregroundStyle(Palette.butter)
                        .frame(width: 26, height: 26)
                        .background(Circle().fill(Palette.ink))
                        .overlay(Circle().stroke(Palette.butter, lineWidth: 2))
                        .offset(x: -16, y: -4)
                        .symbolEffect(.bounce, value: appeared)
                }
            }

            // 金額（いちばん大事なところを大きく）
            if gross > 0 {
                VStack(alignment: .leading, spacing: 2) {
                    Text("\(JPDate.monthLabel(workMonth))分の額面")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Palette.subText)
                    Text(gross.yen)
                        .font(.system(size: 30, weight: .black))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white.opacity(0.85)))
            }

            // ねぎらいのひとこと
            HStack(spacing: 6) {
                Image(systemName: "pawprint.fill")
                    .font(.system(size: 12, weight: .bold))
                Text("先月もお疲れ様でした！")
                    .font(.system(size: 14, weight: .heavy))
            }
            .foregroundStyle(Palette.butter)
            .padding(.horizontal, 16)
            .padding(.vertical, 9)
            .frame(maxWidth: .infinity)
            .background(Capsule().fill(Palette.ink))
        }
        .foregroundStyle(Palette.ink)
        .card(padding: 16, fill: LinearGradient(colors: [Palette.butter, Palette.butterSoft],
                                                startPoint: .topLeading, endPoint: .bottomTrailing))
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(Palette.ink, lineWidth: 2)
        )
        .scaleEffect(appeared ? 1 : 0.92)
        .opacity(appeared ? 1 : 0)
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6).delay(0.15)) {
                appeared = true
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// 次の給料日までの日数と、その日に入る見込み額
struct NextPaydayRow: View {
    let date: Date
    let daysLeft: Int
    let workplaceNames: [String]
    /// その給料日に支払われる勤務の月
    let workMonth: Date
    /// 支払われる見込みの額面
    let gross: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // 1行目：次の給料日・日付・残り日数
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                VStack(alignment: .leading, spacing: 3) {
                    Label("次の給料日", systemImage: "yensign.circle.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.subText)
                    HStack(spacing: 6) {
                        Text(JPDate.monthDayWeek(date))
                            .font(.system(size: 15, weight: .heavy))
                            .monospacedDigit()
                        if !workplaceNames.isEmpty {
                            Text(workplaceNames.joined(separator: "・"))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(Palette.subText)
                                .lineLimit(1)
                        }
                    }
                }
                Spacer(minLength: 0)
                HStack(alignment: .firstTextBaseline, spacing: 1) {
                    Text("あと")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.subText)
                    Text("\(daysLeft)")
                        .font(.system(size: 18, weight: .heavy))
                        .monospacedDigit()
                    Text("日")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Palette.subText)
                }
            }

            Rectangle()
                .fill(Palette.line)
                .frame(height: 1)

            // 2行目：その日に入る見込み額
            HStack(alignment: .firstTextBaseline) {
                Text("\(JPDate.monthLabel(workMonth))の勤務分（見込み）")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.subText)
                Spacer()
                Text(gross.yen)
                    .font(.system(size: 17, weight: .heavy))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .contentTransition(.numericText())
            }
        }
        .foregroundStyle(Palette.ink)
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Palette.card)
        )
        // 細い枠線でひとまとまりに（主役は上の給料見込みなので控えめに）
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Palette.line, lineWidth: 1)
        )
        .accessibilityElement(children: .combine)
    }
}

/// 紙吹雪（一度だけ降らせる）
struct ConfettiBurst: View {
    let startDate: Date
    var duration: Double = 3.2
    @State private var pieces = ConfettiPiece.make(count: 70)

    var body: some View {
        TimelineView(.animation) { timeline in
            let t = timeline.date.timeIntervalSince(startDate)
            Canvas { context, size in
                guard t >= 0, t < duration else { return }
                let fade = t > duration - 0.8 ? (duration - t) / 0.8 : 1
                for piece in pieces {
                    let local = t - piece.delay
                    guard local > 0 else { continue }
                    let x = piece.x * size.width + CGFloat(sin(local * piece.wobble + piece.phase)) * 22
                    let y = -20 + CGFloat(local) * piece.speed
                    guard y < size.height + 20 else { continue }
                    var ctx = context
                    ctx.translateBy(x: x, y: y)
                    ctx.rotate(by: .radians(local * piece.spin))
                    let rect = CGRect(x: -piece.width / 2, y: -piece.height / 2, width: piece.width, height: piece.height)
                    ctx.fill(Path(roundedRect: rect, cornerRadius: 1.5), with: .color(piece.color.opacity(fade)))
                }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct ConfettiPiece {
    let x: CGFloat
    let speed: CGFloat
    let wobble: Double
    let phase: Double
    let spin: Double
    let delay: Double
    let width: CGFloat
    let height: CGFloat
    let color: Color

    static func make(count: Int) -> [ConfettiPiece] {
        let colors: [Color] = [Palette.butter, Palette.butterDeep, Palette.ink, Color.white, Palette.butterSoft]
        return (0..<count).map { _ in
            ConfettiPiece(x: .random(in: 0...1),
                          speed: .random(in: 180...320),
                          wobble: .random(in: 2...5),
                          phase: .random(in: 0...(2 * .pi)),
                          spin: .random(in: -6...6),
                          delay: .random(in: 0...0.8),
                          width: .random(in: 6...10),
                          height: .random(in: 4...6),
                          color: colors.randomElement() ?? Palette.butter)
        }
    }
}
