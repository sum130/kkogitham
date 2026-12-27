//
//  InfoCardPlace.swift
//  Kkogitham
//

import SwiftUI

struct InfoCardPlace: View {
    private let category: String?
    private let name: String
    private let description: String
    private let onPrevious: () -> Void
    private let onNext: () -> Void

    init(
        category: String? = nil,
        name: String,
        description: String,
        onPrevious: @escaping () -> Void,
        onNext: @escaping () -> Void
    ) {
        self.category = category
        self.name = name
        self.description = description
        self.onPrevious = onPrevious
        self.onNext = onNext
    }

    var body: some View {
        VStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                VStack(alignment: .leading, spacing: 2) {
                    if let category, !category.isEmpty {
                        TagLabel(category)
                    }

                    Text(name)
                        .typography(.sub1_m_18)
                        .foregroundStyle(Color.brandDarken500)
                        .lineLimit(1)
                }

                Text(description)
                    .typography(.body4_r_14)
                    .foregroundStyle(Color.brandDarken400)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            ButtonGroup(secondaryAction: onPrevious, primaryAction: onNext)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 16)
        .background(Color.brandLighten100, in: RoundedRectangle(cornerRadius: Radius.r8))
        .shadow(color: .black.opacity(0.1), radius: 20, y: 6)
    }
}
