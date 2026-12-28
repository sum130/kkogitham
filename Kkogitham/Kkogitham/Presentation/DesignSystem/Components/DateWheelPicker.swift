//
//  DateWheelPicker.swift
//  Kkogitham
//

import SwiftUI

struct DateWheelPicker: View {
    @Binding private var selection: Date
    private let minimumDate: Date

    @State private var raw: Date
    @State private var monthCycle = DateWheelPicker.cycleCount / 2
    @State private var dayCycle = DateWheelPicker.cycleCount / 2

    private static let calendar = Calendar(identifier: .gregorian)
    private static let yearCount = 12
    private static let cycleCount = 40

    init(selection: Binding<Date>, minimumDate: Date = Date()) {
        let minimum = Self.calendar.startOfDay(for: minimumDate)
        self._selection = selection
        self.minimumDate = minimum
        self._raw = State(initialValue: max(selection.wrappedValue, minimum))
    }

    var body: some View {
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: Radius.r8)
                .fill(Color.brandPrimary)
                .frame(height: Metrics.barHeight)
                .offset(y: Metrics.barTop)

            HStack(spacing: 0) {
                yearColumn
                monthColumn
                dayColumn
            }

            fade(from: .white.opacity(0.85), to: .white.opacity(0))
                .frame(height: 62)
                .frame(maxHeight: .infinity, alignment: .top)
            fade(from: .white.opacity(0), to: .white.opacity(0.85))
                .frame(height: 62)
                .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .frame(width: 320, height: Metrics.height)
        .background(Color.brandLighten100)
        .clipped()
        .onChange(of: selection) { _, newValue in
            if newValue != max(raw, minimumDate) { raw = max(newValue, minimumDate) }
        }
        .task(id: raw) {
            if raw < minimumDate {
                try? await Task.sleep(for: .milliseconds(400))
                guard !Task.isCancelled, raw < minimumDate else { return }
                withAnimation(.snappy) { raw = minimumDate }
            }
            if selection != max(raw, minimumDate) { selection = max(raw, minimumDate) }
        }
    }

    // MARK: - 열

    private var yearColumn: some View {
        column(
            items: years.map { Item(id: $0, text: String($0) + "년", isDimmed: false) },
            name: "년", width: 120,
            current: parts.year,
            onSelect: { setYear($0) }
        )
    }

    private var monthColumn: some View {
        let items = (0..<Self.cycleCount).flatMap { cycle in
            (1...12).map { month in
                Item(
                    id: cycle * 100 + month,
                    text: String(month) + "월",
                    isDimmed: isBeforeMinimum(year: parts.year, month: month, day: nil)
                )
            }
        }
        return column(
            items: items, name: "월", width: 96,
            current: monthCycle * 100 + parts.month,
            onSelect: { monthCycle = $0 / 100; setMonth($0 % 100) }
        )
    }

    private var dayColumn: some View {
        let count = daysInMonth(year: parts.year, month: parts.month)
        let items = (0..<Self.cycleCount).flatMap { cycle in
            (1...count).map { day in
                Item(
                    id: cycle * 100 + day,
                    text: String(day) + "일",
                    isDimmed: isBeforeMinimum(year: parts.year, month: parts.month, day: day)
                )
            }
        }
        return column(
            items: items, name: "일", width: 104,
            current: dayCycle * 100 + min(parts.day, count),
            onSelect: { dayCycle = $0 / 100; setDay($0 % 100) }
        )
    }

    private struct Item { let id: Int; let text: String; let isDimmed: Bool }

    private func column(
        items: [Item],
        name: String,
        width: CGFloat,
        current: Int,
        onSelect: @escaping (Int) -> Void
    ) -> some View {
        let position = Binding<Int?>(
            get: { current },
            set: { if let value = $0, value != current { onSelect(value) } }
        )
        return ScrollView(.vertical, showsIndicators: false) {
            LazyVStack(spacing: Metrics.rowSpacing) {
                ForEach(items, id: \.id) { item in
                    Text(verbatim: item.text)
                        .font(Font(UIFont.pretendard(.regular, size: 20)))
                        .foregroundStyle(Color.brandDarken500)
                        .opacity(item.isDimmed ? 0.3 : 1)
                        .frame(width: width, height: Metrics.rowHeight)
                        .id(item.id)
                }
            }
            .scrollTargetLayout()
        }
        .contentMargins(.top, Metrics.selectedTop, for: .scrollContent)
        .contentMargins(.bottom, Metrics.height - Metrics.selectedTop - Metrics.rowHeight, for: .scrollContent)
        .scrollPosition(id: position, anchor: .top)
        .scrollTargetBehavior(.viewAligned)
        .frame(width: width, height: Metrics.height)
        .accessibilityElement()
        .accessibilityLabel(name)
        .accessibilityValue(items.first { $0.id == current }?.text ?? "")
        .accessibilityAdjustableAction { direction in
            let step = direction == .increment ? 1 : -1
            if let index = items.firstIndex(where: { $0.id == current }), items.indices.contains(index + step) {
                onSelect(items[index + step].id)
            }
        }
    }

    private func fade(from: Color, to: Color) -> some View {
        LinearGradient(colors: [from, to], startPoint: .top, endPoint: .bottom)
            .allowsHitTesting(false)
    }

    // MARK: - 값 계산

    private struct Parts { var year: Int; var month: Int; var day: Int }

    private func parts(of date: Date) -> Parts {
        let c = Self.calendar.dateComponents([.year, .month, .day], from: date)
        return Parts(year: c.year ?? 2026, month: c.month ?? 1, day: c.day ?? 1)
    }

    private var parts: Parts { parts(of: raw) }
    private var minParts: Parts { parts(of: minimumDate) }

    private var years: [Int] {
        Array(minParts.year..<(minParts.year + Self.yearCount))
    }

    private func daysInMonth(year: Int, month: Int) -> Int {
        let date = Self.calendar.date(from: DateComponents(year: year, month: month, day: 1)) ?? minimumDate
        return Self.calendar.range(of: .day, in: .month, for: date)?.count ?? 30
    }

    private func isBeforeMinimum(year: Int, month: Int, day: Int?) -> Bool {
        let d = day ?? daysInMonth(year: year, month: month)
        guard let date = Self.calendar.date(from: DateComponents(year: year, month: month, day: d)) else { return false }
        return date < minimumDate
    }

    // MARK: - 선택 반영

    private func setYear(_ year: Int) { commit(year: year, month: parts.month, day: parts.day) }
    private func setMonth(_ month: Int) { commit(year: parts.year, month: month, day: parts.day) }
    private func setDay(_ day: Int) { commit(year: parts.year, month: parts.month, day: day) }

    private func commit(year: Int, month: Int, day: Int) {
        let safeDay = min(day, daysInMonth(year: year, month: month))
        guard let date = Self.calendar.date(from: DateComponents(year: year, month: month, day: safeDay)) else { return }
        if date != raw { raw = date }
    }

    private enum Metrics {
        static let height: CGFloat = 160
        static let rowHeight: CGFloat = 32
        static let rowSpacing: CGFloat = 16
        static let selectedTop: CGFloat = 48
        static let barTop: CGFloat = 44
        static let barHeight: CGFloat = 40
    }
}
