import SwiftUI
import UIKit

// MARK: - カード

struct CardModifier: ViewModifier {
    var padding: CGFloat
    var fill: AnyShapeStyle
    var radius: CGFloat = 22

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: radius, style: .continuous)
                    .fill(fill)
                    .shadow(color: Color.black.opacity(0.06), radius: 12, x: 0, y: 4)
            )
    }
}

extension View {
    func card(padding: CGFloat = 16) -> some View {
        modifier(CardModifier(padding: padding, fill: AnyShapeStyle(Palette.card)))
    }

    func card<S: ShapeStyle>(padding: CGFloat = 16, fill: S) -> some View {
        modifier(CardModifier(padding: padding, fill: AnyShapeStyle(fill)))
    }
}

// MARK: - 進捗バー

struct ButterProgressBar: View {
    var value: Double
    var height: CGFloat = 10
    var track: Color = Palette.track

    var body: some View {
        GeometryReader { geo in
            let clamped = min(max(value, 0), 1)
            ZStack(alignment: .leading) {
                Capsule().fill(track)
                Capsule()
                    .fill(LinearGradient(colors: [Palette.butter, Palette.butterDeep],
                                         startPoint: .leading, endPoint: .trailing))
                    .frame(width: clamped > 0 ? max(height, geo.size.width * clamped) : 0)
            }
        }
        .frame(height: height)
        .animation(.spring(response: 0.6, dampingFraction: 0.8), value: value)
    }
}

// MARK: - ピル型の切り替え

struct PillSegment<Value: Hashable>: View {
    struct Item: Identifiable {
        let value: Value
        let title: String
        let icon: String
        var id: Value { value }
    }

    let items: [Item]
    @Binding var selection: Value

    var body: some View {
        HStack(spacing: 8) {
            ForEach(items) { item in
                let selected = item.value == selection
                Button {
                    withAnimation(.snappy) { selection = item.value }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: item.icon)
                            .font(.system(size: 13, weight: .bold))
                        Text(item.title)
                            .font(.system(size: 15, weight: .heavy))
                    }
                    .foregroundStyle(selected ? Palette.ink : Palette.subText)
                    .frame(maxWidth: .infinity)
                    .frame(height: 42)
                    .background(
                        Capsule().fill(selected ? Palette.butter : Palette.chip)
                    )
                    .shadow(color: selected ? Palette.butter.opacity(0.5) : .clear, radius: 6, y: 2)
                }
                .buttonStyle(.plain)
            }
        }
        .sensoryFeedback(.selection, trigger: selection)
    }
}

// MARK: - 見出し・行

struct SectionHeader: View {
    let title: String
    var action: (() -> Void)?

    var body: some View {
        Button {
            action?()
        } label: {
            HStack {
                Text(title)
                    .font(.system(size: 16, weight: .heavy))
                Spacer()
                if action != nil {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .bold))
                }
            }
            .foregroundStyle(Palette.ink)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(action == nil)
    }
}

/// カード内の1行（アイコン・タイトル・値・シェブロン）
struct ValueRow: View {
    var icon: String?
    let title: String
    var value: String?
    var emphasizeValue = false
    var showsChevron = true

    var body: some View {
        HStack(spacing: 12) {
            if let icon {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .regular))
                    .frame(width: 24)
            }
            Text(title)
                .font(.system(size: 14, weight: .bold))
            Spacer(minLength: 8)
            if let value {
                Text(value)
                    .font(.system(size: emphasizeValue ? 15 : 12, weight: emphasizeValue ? .heavy : .medium))
                    .foregroundStyle(emphasizeValue ? Palette.ink : Palette.subText)
                    .lineLimit(1)
                    .monospacedDigit()
            }
            if showsChevron {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .bold))
            }
        }
        .foregroundStyle(Palette.ink)
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }
}

/// 設定トップの大きな行
struct SettingsCardRow<Accessory: View>: View {
    let icon: String
    let title: String
    var subtitle: String?
    @ViewBuilder var accessory: Accessory

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .regular))
                .frame(width: 30)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 16, weight: .heavy))
                if let subtitle {
                    Text(subtitle)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Palette.subText)
                }
            }
            Spacer(minLength: 8)
            accessory
            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .bold))
        }
        .foregroundStyle(Palette.ink)
        .card(padding: 16)
        .contentShape(Rectangle())
    }
}

extension SettingsCardRow where Accessory == EmptyView {
    init(icon: String, title: String, subtitle: String? = nil) {
        self.init(icon: icon, title: title, subtitle: subtitle) { EmptyView() }
    }
}

struct RowDivider: View {
    var body: some View {
        Rectangle()
            .fill(Palette.line)
            .frame(height: 1)
            .padding(.horizontal, 14)
    }
}

// MARK: - 小さなタイル

struct StatTile: View {
    let icon: String
    var iconColor: Color = Palette.ink
    let title: String
    let value: String

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .medium))
                .foregroundStyle(iconColor)
                .frame(height: 26)
            Text(title)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Palette.subText)
            Text(value)
                .font(.system(size: 17, weight: .heavy))
                .foregroundStyle(Palette.ink)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
        .padding(.horizontal, 6)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Palette.card)
                .shadow(color: Color.black.opacity(0.06), radius: 10, y: 3)
        )
    }
}

// MARK: - ボタン

struct ButterButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .heavy))
            .foregroundStyle(Palette.ink)
            .frame(maxWidth: .infinity)
            .frame(height: 52)
            .background(Capsule().fill(Palette.butter))
            .shadow(color: Palette.butter.opacity(0.55), radius: 8, y: 3)
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

struct OutlineButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .heavy))
            .foregroundStyle(Palette.ink)
            .frame(maxWidth: .infinity)
            .frame(height: 44)
            .background(Capsule().fill(Palette.card))
            .overlay(Capsule().stroke(Palette.line, lineWidth: 1.5))
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

struct PressScaleStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.55), value: configuration.isPressed)
    }
}

// MARK: - 吹き出し

struct SpeechBubble: View {
    let text: String
    /// しっぽの位置（吹き出しの中心からの横のずれ）
    var tailOffset: CGFloat = 0

    var body: some View {
        Text(text)
            .font(.system(size: 13, weight: .heavy))
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Palette.butter)
            )
            .overlay(alignment: .bottom) {
                Triangle()
                    .fill(Palette.butter)
                    .frame(width: 14, height: 8)
                    .rotationEffect(.degrees(180))
                    .offset(x: tailOffset, y: 7)
            }
            .fixedSize()
    }
}

/// 吹き出しの幅を測るためのキー
struct BubbleWidthKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

// MARK: - 目標のサムネイル

struct GoalThumbnail: View {
    let goal: SavingGoal
    var size: CGFloat = 56

    var body: some View {
        Group {
            if let data = goal.imageData, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    LinearGradient(colors: [Palette.butterPale, Palette.butter],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                    Image(systemName: goal.symbolName)
                        .font(.system(size: size * 0.42, weight: .semibold))
                        .foregroundStyle(Palette.ink)
                }
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: size * 0.22, style: .continuous))
    }
}

// MARK: - フォーム共通の見た目

extension View {
    /// Form をアイボリー背景に揃える
    func ivoryForm() -> some View {
        self
            .scrollContentBackground(.hidden)
            .background(Palette.ivory)
    }
}

/// 金額入力欄（右寄せ・円）
struct YenField: View {
    let title: String
    @Binding var value: Int

    var body: some View {
        HStack {
            Text(title)
            Spacer()
            TextField("0", value: $value, format: .number)
                .keyboardType(.numberPad)
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 140)
            Text("円")
                .foregroundStyle(Palette.subText)
        }
    }
}
