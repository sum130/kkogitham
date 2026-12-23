//
//  ButtonGroup.swift
//  Kkogitham
//

import SwiftUI

struct ButtonGroup: View {
    private let secondaryTitle: String
    private let primaryTitle: String
    private let secondaryAction: () -> Void
    private let primaryAction: () -> Void

    init(
        secondaryTitle: String = "이전",
        primaryTitle: String = "다음",
        secondaryAction: @escaping () -> Void,
        primaryAction: @escaping () -> Void
    ) {
        self.secondaryTitle = secondaryTitle
        self.primaryTitle = primaryTitle
        self.secondaryAction = secondaryAction
        self.primaryAction = primaryAction
    }

    var body: some View {
        HStack(spacing: Self.spacing) {
            PrimaryButton(secondaryTitle, kind: .secondary, action: secondaryAction)
            PrimaryButton(primaryTitle, kind: .primary, action: primaryAction)
        }
    }

    private static let spacing: CGFloat = 8
}
