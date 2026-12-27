//
//  Dialog.swift
//  Kkogitham
//

import SwiftUI

struct Dialog: View {
    private let title: String
    private let message: String?
    private let secondaryTitle: String
    private let primaryTitle: String
    private let secondaryAction: () -> Void
    private let primaryAction: () -> Void

    init(
        title: String,
        message: String? = nil,
        secondaryTitle: String,
        primaryTitle: String,
        secondaryAction: @escaping () -> Void,
        primaryAction: @escaping () -> Void
    ) {
        self.title = title
        self.message = message
        self.secondaryTitle = secondaryTitle
        self.primaryTitle = primaryTitle
        self.secondaryAction = secondaryAction
        self.primaryAction = primaryAction
    }

    var body: some View {
        VStack(spacing: 20) {
            VStack(spacing: 8) {
                Text(title)
                    .typography(.body1_sb_16)
                    .foregroundStyle(Color.brandDarken500)

                if let message {
                    Text(message)
                        .typography(.body4_r_14)
                        .foregroundStyle(Color.brandDarken400)
                }
            }
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity)
            .accessibilityElement(children: .combine)

            ButtonGroup(
                secondaryTitle: secondaryTitle,
                primaryTitle: primaryTitle,
                secondaryAction: secondaryAction,
                primaryAction: primaryAction
            )
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 18)
        .frame(width: 332)
        .background(Color.brandLighten100, in: RoundedRectangle(cornerRadius: Radius.r8))
        .accessibilityAddTraits(.isModal)
    }
}
