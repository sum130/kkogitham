//
//  PageIndicator.swift
//  Kkogitham
//

import SwiftUI

struct PageIndicator: View {
    private let count: Int
    private let current: Int
    private let maxVisible: Int

    init(count: Int, current: Int, maxVisible: Int = 7) {
        self.count = max(count, 0)
        self.current = min(max(current, 0), max(count - 1, 0))
        self.maxVisible = max(maxVisible, 3)
    }

    var body: some View {
        if count > 1 {
            HStack(spacing: 8) {
                ForEach(visibleRange, id: \.self) { index in
                    Capsule()
                        .fill(index == current ? Color.brandMain : Color.brandDarken400)
                        .frame(width: index == current ? 20 : 8, height: 8)
                }
            }
            .animation(.snappy(duration: 0.2), value: current)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("페이지")
            .accessibilityValue("\(count)개 중 \(current + 1)번째")
        }
    }

    private var visibleRange: Range<Int> {
        guard count > maxVisible else { return 0..<count }
        let start = min(max(current - maxVisible / 2, 0), count - maxVisible)
        return start..<(start + maxVisible)
    }
}
