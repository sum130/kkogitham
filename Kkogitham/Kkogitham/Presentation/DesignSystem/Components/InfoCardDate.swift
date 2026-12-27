//
//  InfoCardDate.swift
//  Kkogitham
//

import SwiftUI

struct InfoCardDate: View {
    private let dateText: String
    private let remainingText: String
    private let selectedChip: DateChip.Kind?
    private let onChipTap: (DateChip.Kind) -> Void
    private let onPrevious: () -> Void
    private let onNext: () -> Void

    init(
        dateText: String,
        remainingText: String,
        selectedChip: DateChip.Kind?,
        onChipTap: @escaping (DateChip.Kind) -> Void,
        onPrevious: @escaping () -> Void,
        onNext: @escaping () -> Void
    ) {
        self.dateText = dateText
        self.remainingText = remainingText
        self.selectedChip = selectedChip
        self.onChipTap = onChipTap
        self.onPrevious = onPrevious
        self.onNext = onNext
    }

    var body: some View {
        VStack(spacing: 20) {
            VStack(alignment: .leading, spacing: 16) {
                dateInfo

                HStack(spacing: 8) {
                    ForEach(DateChip.Kind.allCases, id: \.self) { kind in
                        DateChip(kind, isSelected: kind == selectedChip) {
                            onChipTap(kind)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            ButtonGroup(secondaryAction: onPrevious, primaryAction: onNext)
        }
        .padding(20)
        .background(Color.brandLighten100, in: RoundedRectangle(cornerRadius: Radius.r8))
        .shadow(color: .black.opacity(0.1), radius: 20, y: 6)
    }

    private var dateInfo: some View {
        VStack(alignment: .leading, spacing: 4) {
            VStack(alignment: .leading, spacing: 2) {
                Text("설정한 날짜")
                    .typography(.body4_r_14)

                Text(dateText)
                    .typography(.sub1_m_18)
            }
            .foregroundStyle(Color.brandDarken500)

            Text(remainingText)
                .typography(.body3_m_14)
                .foregroundStyle(Color.brandDarken400)
        }
    }
}
