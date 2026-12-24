//
//  Toast.swift
//  Kkogitham
//

import SwiftUI

struct Toast: View {
    private let message: String

    init(_ message: String) {
        self.message = message
    }

    var body: some View {
        HStack(spacing: 4) {
            Image(.error)
                .resizable()
                .scaledToFit()
                .frame(width: 24, height: 24)
                .accessibilityHidden(true)

            Text(message)
                .typography(.body3_m_14)
                .foregroundStyle(Color.brandLighten100)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 8)
        .background(Color.brandDarken500.opacity(0.6), in: Capsule())
        .accessibilityElement(children: .combine)
    }
}
