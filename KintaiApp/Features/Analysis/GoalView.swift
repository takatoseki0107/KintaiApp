import SwiftUI
import SwiftData

enum GoalEditorTarget: Identifiable {
    case new
    case edit(SavingGoal)

    var id: String {
        switch self {
        case .new: return "new"
        case .edit(let goal): return "edit-\(goal.persistentModelID.hashValue)"
        }
    }
}

/// 貯金目標・欲しいもの
struct GoalView: View {
    @Query(sort: \SavingGoal.createdAt) private var goals: [SavingGoal]
    @State private var selectedIndex = 0
    @State private var editorTarget: GoalEditorTarget?
    @State private var depositGoal: SavingGoal?

    var body: some View {
        SheetScroll(spacing: 14, topPadding: 14) {
            if goals.isEmpty {
                emptyState
            } else {
                if goals.count > 1 {
                    goalChips
                }
                let goal = goals[min(selectedIndex, goals.count - 1)]
                GoalCard(goal: goal,
                         onEdit: { editorTarget = .edit(goal) },
                         onDeposit: { depositGoal = goal })
                tiles(for: goal)
            }

            Button {
                editorTarget = .new
            } label: {
                Label("新しい目標を追加", systemImage: "plus")
            }
            .buttonStyle(ButterButtonStyle())
            .padding(.top, 4)
        }
        .sheet(item: $editorTarget) { target in
            switch target {
            case .new: GoalEditorView(goal: nil)
            case .edit(let goal): GoalEditorView(goal: goal)
            }
        }
        .sheet(item: $depositGoal) { goal in
            DepositSheet(goal: goal)
                .presentationDetents([.height(340)])
        }
    }

    private var goalChips: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(Array(goals.enumerated()), id: \.element.persistentModelID) { index, goal in
                    let selected = index == min(selectedIndex, goals.count - 1)
                    Button {
                        withAnimation(.snappy) { selectedIndex = index }
                    } label: {
                        Text(goal.name)
                            .font(.system(size: 13, weight: .heavy))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(selected ? Palette.ink : Palette.chip))
                            .foregroundStyle(selected ? Color.white : Palette.ink)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .scrollIndicators(.hidden)
    }

    private func tiles(for goal: SavingGoal) -> some View {
        HStack(spacing: 10) {
            StatTile(icon: "yensign.circle", iconColor: Palette.butterDeep, title: "貯金額", value: goal.savedAmount.yen)
            StatTile(icon: "calendar", title: "期限",
                     value: goal.deadline.map { JPDate.format($0, "yyyy年M月") } ?? "未設定")
            StatTile(icon: "chart.bar", iconColor: Palette.butterDeep, title: "毎月の目標",
                     value: goal.monthlyTarget > 0 ? goal.monthlyTarget.yen : "—")
        }
    }

    private var emptyState: some View {
        VStack(spacing: 14) {
            SittingCatView()
                .frame(height: 64)
            Text("欲しいものや貯金の目標を登録しよう")
                .font(.system(size: 15, weight: .heavy))
            Text("目標に近づくほど、猫がゴールに向かって走ります。")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Palette.subText)
        }
        .foregroundStyle(Palette.ink)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 28)
        .card(padding: 16)
    }
}

/// 目標カード（猫がゴールへ走る進捗バーつき）
struct GoalCard: View {
    let goal: SavingGoal
    var onEdit: () -> Void
    var onDeposit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 14) {
                GoalThumbnail(goal: goal, size: 64)
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Text(goal.name)
                            .font(.system(size: 17, weight: .heavy))
                            .lineLimit(1)
                        Image(systemName: goal.symbolName)
                            .font(.system(size: 13))
                            .foregroundStyle(Palette.butterDeep)
                    }
                    Text("目標金額 \(goal.targetAmount.yen)")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Palette.subText)
                }
                Spacer()
                Button(action: onEdit) {
                    Image(systemName: "pencil")
                        .font(.system(size: 16, weight: .bold))
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Palette.chip))
                }
                .buttonStyle(PressScaleStyle())
                .accessibilityLabel("目標を編集")
            }

            GoalRunTrack(progress: goal.progress, remaining: goal.remaining, achieved: goal.isAchieved)

            HStack(alignment: .firstTextBaseline) {
                Text("\(goal.savedAmount.yen) / \(goal.targetAmount.yen)")
                    .font(.system(size: 13, weight: .bold))
                    .monospacedDigit()
                Spacer()
                Text(goal.progress.percentText)
                    .font(.system(size: 20, weight: .black))
                    .monospacedDigit()
                    .contentTransition(.numericText())
            }

            Button(action: onDeposit) {
                Label("貯金を記録", systemImage: "yensign.circle")
            }
            .buttonStyle(OutlineButtonStyle())

            if !goal.memo.isEmpty {
                Text(goal.memo)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Palette.subText)
            }
        }
        .foregroundStyle(Palette.ink)
        .card(padding: 18)
    }
}

/// 猫が進捗に合わせてゴールの旗へ走るトラック
struct GoalRunTrack: View {
    let progress: Double
    let remaining: Int
    let achieved: Bool

    private let catWidth: CGFloat = 62
    private var catHeight: CGFloat { catWidth / CatArt.aspect }
    /// ゴールのトロフィーの大きさ（画像は 239 × 282 px）
    private let trophyHeight: CGFloat = 46
    private var trophyWidth: CGFloat { trophyHeight * 239 / 282 }
    /// 達成時の「トロフィーに乗った猫」の大きさ（画像は 184 × 230 px）
    private let winHeight: CGFloat = 84
    private var winWidth: CGFloat { winHeight * 184 / 230 }
    /// 座っている猫の高さ
    private let sitHeight: CGFloat = 50
    private let trackY: CGFloat = 112
    /// 吹き出しの幅（実際の幅を測って更新する）と高さ
    @State private var bubbleWidth: CGFloat = 140
    private let bubbleHeight: CGFloat = 31

    /// 貯金が 1 円以上あり、まだ達成していないときだけ歩く
    private var isWalking: Bool { progress > 0 && !achieved }

    var body: some View {
        GeometryReader { geo in
            let width = geo.size.width
            let goalWidth = achieved ? winWidth : trophyWidth
            let trackWidth = width - goalWidth - 6
            // CGFloat にそろえておく（Double と混ぜると古い Xcode で型があいまいになる）
            let clamped = CGFloat(min(max(progress, 0), 1))
            let catX = min(max(trackWidth * clamped, catWidth / 2), trackWidth - catWidth / 2 + 12)
            // 吹き出しは猫の頭の真上に出す。端からはみ出すときは吹き出しだけずらし、しっぽは猫を指す
            let anchor = bubbleAnchor(width: width, clamped: clamped, catX: catX)
            let bubbleX = min(max(anchor.x, bubbleWidth / 2 + 2), width - bubbleWidth / 2 - 2)
            let tailOffset = min(max(anchor.x - bubbleX, -bubbleWidth / 2 + 16), bubbleWidth / 2 - 16)
            let bubbleY = anchor.y - 10 - bubbleHeight / 2

            ZStack(alignment: .topLeading) {
                // トラック
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white)
                    Capsule()
                        .fill(LinearGradient(colors: [Palette.butter, Palette.butterDeep],
                                             startPoint: .leading, endPoint: .trailing))
                        .frame(width: clamped > 0 ? max(18, trackWidth * clamped) : 0)
                    Capsule().stroke(Palette.ink, lineWidth: 2)
                }
                .frame(width: trackWidth, height: 18)
                .position(x: trackWidth / 2, y: trackY)

                if achieved {
                    // ゴール達成：猫がトロフィーの上に乗る
                    Image("GoalCatTrophy")
                        .resizable()
                        .scaledToFit()
                        .frame(width: winWidth, height: winHeight)
                        .position(x: width - winWidth / 2, y: trackY + 9 - winHeight / 2)
                        .transition(.scale(scale: 0.6, anchor: .bottom).combined(with: .opacity))
                } else {
                    // ゴールのトロフィー
                    Image("GoalTrophy")
                        .resizable()
                        .scaledToFit()
                        .frame(width: trophyWidth, height: trophyHeight)
                        .position(x: width - trophyWidth / 2, y: trackY + 9 - trophyHeight / 2)
                }

                // 猫：0円のときは座って待つ。1円でも貯まったら走り出す（達成時はトロフィーの上）
                if achieved {
                    EmptyView()
                } else if clamped == 0 {
                    SittingCatView()
                        .frame(width: sitHeight * SittingCatArt.aspect, height: sitHeight)
                        .position(x: sitHeight * SittingCatArt.aspect / 2 + 4,
                                  y: trackY - 9 - sitHeight * (0.5 - SittingCatArt.bottomPadding))
                        .transition(.opacity)
                } else {
                    RunningCatView(isRunning: isWalking)
                        .frame(width: catWidth, height: catHeight)
                        .position(x: catX, y: trackY - 9 - catHeight * (0.5 - CatArt.bottomPadding))
                        .transition(.opacity)
                }

                // 吹き出し
                SpeechBubble(text: achieved ? "目標達成おめでとう！" : "あと \(remaining.yen)！",
                             tailOffset: tailOffset)
                    .background(GeometryReader { proxy in
                        Color.clear.preference(key: BubbleWidthKey.self, value: proxy.size.width)
                    })
                    .onPreferenceChange(BubbleWidthKey.self) { bubbleWidth = $0 }
                    .position(x: bubbleX, y: bubbleY)

            }
            .animation(.spring(response: 0.7, dampingFraction: 0.75), value: progress)
            .animation(.spring(response: 0.6, dampingFraction: 0.65), value: achieved)
        }
        .frame(height: 128)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(achieved ? "目標達成" : "達成率 \(progress.percentText)、あと\(remaining.yen)")
    }
}

extension GoalRunTrack {
    /// 吹き出しのしっぽが指す位置（猫の頭のあたり）
    private func bubbleAnchor(width: CGFloat, clamped: CGFloat, catX: CGFloat) -> CGPoint {
        if achieved {
            // トロフィーに乗った猫：画像の右寄りに頭がある
            return CGPoint(x: width - winWidth * 0.25, y: trackY + 9 - winHeight + 2)
        }
        if clamped == 0 {
            // 座っている猫
            let sitWidth = sitHeight * SittingCatArt.aspect
            return CGPoint(x: sitWidth / 2 + 4 + sitWidth * 0.25,
                           y: trackY - 9 - sitHeight * (1 - SittingCatArt.bottomPadding))
        }
        // 走っている猫（右向きなので頭は右寄り。しっぽより少し低い頭の上に合わせる）
        return CGPoint(x: catX + catWidth * 0.32,
                       y: trackY - 9 - catHeight * (1 - CatArt.bottomPadding) + catHeight * 0.18)
    }
}

#Preview {
    GoalView()
        .modelContainer(PreviewSupport.container)
}
