//
//  PrimaryButton.swift
//  Kkogitham
//

import SwiftUI

struct PrimaryButton: View {

    enum Kind {
        case primary, secondary
    }

    private let title: String
    private let kind: Kind
    private let action: () -> Void

    init(_ title: String, kind: Kind = .primary, action: @escaping () -> Void) {
        self.title = title
        self.kind = kind
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
        }
        .buttonStyle(PrimaryButtonStyle(kind: kind))
    }
}

struct PrimaryButtonStyle: ButtonStyle {

    enum VisualState {
        case normal, pressed, disabled
    }

    let kind: PrimaryButton.Kind

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let state = visualState(isPressed: configuration.isPressed)

        configuration.label
            .typography(.button_m_16)
            .foregroundStyle(foreground(for: state))
            .padding(.horizontal, Self.horizontalPadding)
            .frame(maxWidth: .infinity)
            .frame(height: Self.height)
            .background(background(for: state), in: RoundedRectangle(cornerRadius: Radius.r8))
            .contentShape(RoundedRectangle(cornerRadius: Radius.r8))
    }

    private func visualState(isPressed: Bool) -> VisualState {
        if !isEnabled { return .disabled }
        return isPressed ? .pressed : .normal
    }

    static let height: CGFloat = 52
    static let horizontalPadding: CGFloat = 10

    // MARK: 색 (종류 × 상태)

    private func background(for state: VisualState) -> Color {
        switch (kind, state) {
        case (.primary, .normal):    return Color.brandDarken500
        case (.primary, .pressed):   return Color.brandDarken300
        case (.primary, .disabled):  return Color.buttonBgDisabled

        case (.secondary, .normal):   return Color.brandDarken100
        case (.secondary, .pressed):  return Color.brandDarken200
        case (.secondary, .disabled): return Color.buttonBgDisabled
        }
    }

    private func foreground(for state: VisualState) -> Color {
        switch (kind, state) {
        case (.primary, .normal), (.primary, .pressed): return Color.brandLighten100
        case (.primary, .disabled):                     return Color.textPrimary

        case (.secondary, .normal):   return Color.brandDarken500
        case (.secondary, .pressed):  return Color.brandDarken100
        case (.secondary, .disabled): return Color.textPrimary
        }
    }
}
