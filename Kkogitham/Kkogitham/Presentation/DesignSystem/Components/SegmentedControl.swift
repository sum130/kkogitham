//
//  SegmentedControl.swift
//  Kkogitham
//

import SwiftUI

struct SegmentedControl: View {
    private let titles: [String]
    @Binding private var selection: Int
    @Namespace private var highlight

    init(titles: [String], selection: Binding<Int>) {
        self.titles = titles
        self._selection = selection
    }

    var body: some View {
        HStack(spacing: 4) {
            ForEach(titles.indices, id: \.self) { index in
                segment(index)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.brandDarken100, in: Capsule())
    }

    private func segment(_ index: Int) -> some View {
        let isSelected = index == selection
        return Button {
            withAnimation(.snappy(duration: 0.2)) { selection = index }
        } label: {
            Text(titles[index])
                .typography(.label_m_14)
                .foregroundStyle(isSelected ? Color.brandLighten100 : Color.brandDarken500)
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background {
                    if isSelected {
                        Capsule()
                            .fill(Color.brandDarken500)
                            .matchedGeometryEffect(id: "highlight", in: highlight)
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
