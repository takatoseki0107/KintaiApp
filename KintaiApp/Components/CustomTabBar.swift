import SwiftUI

/// 選択中のタブが丸いノブになって浮き上がり、土台が下に沈むカスタムタブバー
struct CustomTabBar: View {
    @Binding var selection: AppTab
    @Namespace private var knobSpace

    private let barHeight: CGFloat = 64

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                tabButton(tab)
            }
        }
        .padding(.horizontal, 10)
        .frame(height: barHeight)
        .background(Palette.ink.ignoresSafeArea(edges: .bottom))
        .sensoryFeedback(.selection, trigger: selection)
    }

    private func tabButton(_ tab: AppTab) -> some View {
        let isSelected = tab == selection
        return Button {
            guard !isSelected else { return }
            withAnimation(.spring(response: 0.45, dampingFraction: 0.68)) {
                selection = tab
            }
        } label: {
            ZStack {
                if isSelected {
                    // 土台：ノブの周りの黒いリング（シートを押し下げるように見せる）
                    Circle()
                        .fill(Palette.ink)
                        .frame(width: 78, height: 78)
                        .matchedGeometryEffect(id: "base", in: knobSpace)
                    // ノブ
                    Circle()
                        .fill(
                            LinearGradient(colors: [Palette.butter, Palette.butterDeep],
                                           startPoint: .top, endPoint: .bottom)
                        )
                        .frame(width: 60, height: 60)
                        .shadow(color: Palette.butter.opacity(0.45), radius: 10, y: 2)
                        .matchedGeometryEffect(id: "knob", in: knobSpace)
                }
                Image(systemName: isSelected ? tab.selectedIcon : tab.icon)
                    .font(.system(size: isSelected ? 24 : 21, weight: isSelected ? .bold : .regular))
                    .foregroundStyle(isSelected ? Palette.ink : Color.white.opacity(0.88))
            }
            .offset(y: isSelected ? -22 : 0)
            .frame(maxWidth: .infinity)
            .frame(height: barHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(tab.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

private struct TabBarPreview: View {
    @State private var tab: AppTab = .analysis

    var body: some View {
        VStack(spacing: 0) {
            Palette.ivory.clipShape(SheetShape())
            CustomTabBar(selection: $tab)
        }
        .background(Palette.ink)
    }
}

#Preview {
    TabBarPreview()
}
