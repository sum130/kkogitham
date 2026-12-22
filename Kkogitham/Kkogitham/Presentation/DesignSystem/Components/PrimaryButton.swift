//
//  PrimaryButton.swift
//  Kkogitham
//

import SwiftUI

struct PrimaryButton: View {
    private let title: String
    private let action: () -> Void

    init(_ title: String, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
        }
        .buttonStyle(PrimaryButtonStyle())
    }
}

struct PrimaryButtonStyle: ButtonStyle {

    enum VisualState {
        case normal, pressed, disabled
    }

    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let state = visualState(isPressed: configuration.isPressed)

        configuration.label
            .typography(.button_m_16)
            .foregroundStyle(state.foreground)
            .padding(.horizontal, Self.horizontalPadding)
            .frame(maxWidth: .infinity)
            .frame(height: Self.height)
            .background(state.background, in: RoundedRectangle(cornerRadius: Radius.r8))
            .contentShape(RoundedRectangle(cornerRadius: Radius.r8))
    }

    private func visualState(isPressed: Bool) -> VisualState {
        if !isEnabled { return .disabled }
        return isPressed ? .pressed : .normal
    }

    static let height: CGFloat = 52
    static let horizontalPadding: CGFloat = 10
}

// MARK: - 색
private extension PrimaryButtonStyle.VisualState {

    var background: Color {
        switch self {
        case .normal:   return Color.darken500
        case .pressed:  return Color.darken300
        case .disabled: return Color.darken100
        }
    }

    var foreground: Color {
        switch self {
        case .normal, .pressed: return Color.lighten100
        case .disabled:         return Color.grayBlack
        }
    }
}
