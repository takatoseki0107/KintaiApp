import SwiftUI
import SwiftData

enum ShiftEditorTarget: Identifiable {
    case new(Date)
    case edit(Shift)

    var id: String {
        switch self {
        case .new(let date): return "new-\(date.timeIntervalSince1970)"
        case .edit(let shift): return "edit-\(shift.persistentModelID.hashValue)"
        }
    }
}

struct ShiftCalendarView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \Shift.start) private var shifts: [Shift]
    @Query(sort: \Workplace.sortOrder) private var workplaces: [Workplace]
    @Query(sort: \Bonus.date) private var bonuses: [Bonus]

    @State private var displayedMonth = JPDate.startOfMonth(Date())
    @State private var selectedDate = JPDate.calendar.startOfDay(for: Date())
    @State private var editorTarget: ShiftEditorTarget?

    private var calendar: Calendar { JPDate.calendar }

    var body: some View {
        let byDay = Dictionary(grouping: shifts) { calendar.startOfDay(for: $0.start) }
        let dayShifts = (byDay[calendar.startOfDay(for: selectedDate)] ?? []).sorted { $0.start < $1.start }
        let monthSummary = PayrollService.summary(month: displayedMonth, shifts: shifts,
                                                  workplaces: workplaces, bonuses: bonuses)

        ScreenScaffold(title: "カレンダー") {
            SheetScroll(spacing: 14) {
                calendarCard(byDay: byDay)

                VStack(alignment: .leading, spacing: 10) {
                    dayHeader(dayShifts)

                    ForEach(dayShifts) { shift in
                        Button {
                            editorTarget = .edit(shift)
                        } label: {
                            ShiftRow(shift: shift)
                        }
                        .buttonStyle(.plain)
                    }

                    // 記録ボタン（すでに勤務がある日は「追加」として下に出す）
                    if dayShifts.isEmpty {
                        recordButton
                    } else {
                        addMoreButton
                    }
                }

                legend(summary: monthSummary)
            }
        }
        .sheet(item: $editorTarget) { target in
            switch target {
            case .new(let date): ShiftEditorView(mode: .new(date))
            case .edit(let shift): ShiftEditorView(mode: .edit(shift))
            }
        }
    }

    // MARK: - 選んだ日の勤務

    private func dayHeader(_ dayShifts: [Shift]) -> some View {
        let working = dayShifts.filter { !$0.isOff }
        let total = working.reduce(0) { $0 + $1.estimatedPay.gross }
        return HStack(alignment: .firstTextBaseline) {
            Text(JPDate.monthDayWeek(selectedDate))
                .font(.system(size: 17, weight: .heavy))
            Spacer()
            if !working.isEmpty {
                Text("\(working.count)件・\(total.yen)")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Palette.subText)
                    .monospacedDigit()
            }
        }
        .foregroundStyle(Palette.ink)
        .padding(.horizontal, 4)
    }

    /// まだ何も記録していない日：大きめの記録ボタン
    private var recordButton: some View {
        Button {
            editorTarget = .new(selectedDate)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: "plus")
                    .font(.system(size: 16, weight: .black))
                    .foregroundStyle(Palette.butter)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(Palette.ink))
                VStack(alignment: .leading, spacing: 2) {
                    Text("この日の勤務を記録")
                        .font(.system(size: 15, weight: .heavy))
                    Text("タップして勤務先・時間を入力")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Palette.ink.opacity(0.6))
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .bold))
            }
            .foregroundStyle(Palette.ink)
            .card(padding: 14, fill: Palette.butterPale)
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(Palette.butterDeep, lineWidth: 1.5)
            )
        }
        .buttonStyle(PressScaleStyle())
    }

    /// すでに勤務がある日：点線の「追加」ボタン
    private var addMoreButton: some View {
        Button {
            editorTarget = .new(selectedDate)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 18))
                    .foregroundStyle(Palette.butterDeep)
                Text("この日にもう1件追加")
                    .font(.system(size: 14, weight: .heavy))
            }
            .foregroundStyle(Palette.ink)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Palette.card.opacity(0.6))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(Palette.butterDeep, style: StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
            )
        }
        .buttonStyle(PressScaleStyle())
        .accessibilityLabel("この日に勤務を追加")
    }

    // MARK: - カレンダー

    private func calendarCard(byDay: [Date: [Shift]]) -> some View {
        let days = JPDate.gridDays(for: displayedMonth)
        return VStack(spacing: 10) {
            HStack {
                monthButton(systemName: "chevron.left", delta: -1)
                Spacer()
                Text(JPDate.yearMonth(displayedMonth))
                    .font(.system(size: 17, weight: .heavy))
                    .contentTransition(.numericText())
                Spacer()
                monthButton(systemName: "chevron.right", delta: 1)
            }
            .foregroundStyle(Palette.ink)

            HStack(spacing: 0) {
                ForEach(Array(JPDate.weekdaySymbols.enumerated()), id: \.offset) { index, symbol in
                    Text(symbol)
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundStyle(Palette.ink)
                        .frame(width: 26, height: 24)
                        .background {
                            if index == 6 {
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(Palette.butter)
                            }
                        }
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 4) {
                ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                    if let day {
                        DayCell(date: day,
                                shifts: byDay[day] ?? [],
                                isSelected: calendar.isDate(day, inSameDayAs: selectedDate),
                                isToday: calendar.isDateInToday(day))
                            .onTapGesture {
                                withAnimation(.snappy) { selectedDate = day }
                            }
                    } else {
                        Color.clear.frame(height: 48)
                    }
                }
            }
        }
        .card(padding: 14)
        .simultaneousGesture(
            DragGesture(minimumDistance: 30)
                .onEnded { value in
                    guard abs(value.translation.width) > abs(value.translation.height) else { return }
                    changeMonth(value.translation.width < 0 ? 1 : -1)
                }
        )
        .sensoryFeedback(.selection, trigger: selectedDate)
    }

    private func monthButton(systemName: String, delta: Int) -> some View {
        Button {
            changeMonth(delta)
        } label: {
            Image(systemName: systemName)
                .font(.system(size: 15, weight: .bold))
                .frame(width: 34, height: 34)
                .background(Circle().fill(Palette.chip))
        }
        .buttonStyle(PressScaleStyle())
    }

    private func changeMonth(_ delta: Int) {
        withAnimation(.snappy) {
            displayedMonth = JPDate.addMonths(delta, to: displayedMonth)
            // 選択日を新しい月の1日（今月なら今日）に移す
            if JPDate.isSameMonth(displayedMonth, Date()) {
                selectedDate = calendar.startOfDay(for: Date())
            } else {
                selectedDate = displayedMonth
            }
        }
    }

    // MARK: - 凡例と月の集計

    private func legend(summary: PaySummary) -> some View {
        VStack(spacing: 10) {
            HStack(spacing: 18) {
                ForEach([ShiftKind.night, .day, .holiday, .off]) { kind in
                    HStack(spacing: 5) {
                        Circle().fill(kind.dotColor).frame(width: 8, height: 8)
                        Text(kind.label)
                            .font(.system(size: 12, weight: .bold))
                    }
                }
            }
            .frame(maxWidth: .infinity)

            RowDivider()

            HStack {
                Text("\(JPDate.monthLabel(displayedMonth))の勤務 \(summary.workCount)回")
                Spacer()
                Text("見込み \(summary.gross.yen)")
                    .monospacedDigit()
            }
            .font(.system(size: 12, weight: .bold))
            .foregroundStyle(Palette.subText)
            .padding(.horizontal, 6)
        }
        .foregroundStyle(Palette.ink)
        .card(padding: 14, fill: Color(hex: 0xF4F0E8))
    }
}

/// カレンダーの1日
struct DayCell: View {
    let date: Date
    let shifts: [Shift]
    let isSelected: Bool
    let isToday: Bool

    var body: some View {
        VStack(spacing: 3) {
            Text("\(JPDate.calendar.component(.day, from: date))")
                .font(.system(size: 15, weight: isSelected || isToday ? .heavy : .semibold))
                .foregroundStyle(Palette.ink)
                .frame(width: 34, height: 34)
                .background {
                    if isSelected {
                        Circle().fill(Palette.butter)
                    } else if isToday {
                        Circle().stroke(Palette.butterDeep, lineWidth: 2)
                    }
                }
            HStack(spacing: 3) {
                ForEach(Array(shifts.prefix(3).enumerated()), id: \.offset) { _, shift in
                    Circle()
                        .fill(shift.kind.dotColor)
                        .frame(width: 6, height: 6)
                }
            }
            .frame(height: 6)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 48)
        .contentShape(Rectangle())
    }
}

/// シフト1件の行
struct ShiftRow: View {
    let shift: Shift

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: shift.kind.symbol)
                .font(.system(size: 22))
                .foregroundStyle(shift.kind.tint)
                .frame(width: 30)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(shift.title)
                        .font(.system(size: 15, weight: .heavy))
                    if let name = shift.workplace?.name {
                        Text(name)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(Palette.subText)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(Palette.chip))
                    }
                }
                if !shift.isOff {
                    Text(JPDate.timeRange(shift.start, shift.end))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Palette.subText)
                        .monospacedDigit()
                }
            }
            Spacer()
            if !shift.isOff {
                Text(shift.estimatedPay.gross.yen)
                    .font(.system(size: 15, weight: .heavy))
                    .monospacedDigit()
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Palette.gray)
        }
        .foregroundStyle(Palette.ink)
        .card(padding: 16)
    }
}

#Preview {
    ShiftCalendarView()
        .environment(AppRouter())
        .modelContainer(PreviewSupport.container)
}
