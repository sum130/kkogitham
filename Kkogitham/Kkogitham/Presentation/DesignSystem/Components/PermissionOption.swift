//
//  PermissionOption.swift
//  Kkogitham
//

import SwiftUI

struct PermissionOption: View {
    private let icon: Image
    private let title: String
    private let description: String

    init(icon: Image, title: String, description: String) {
        self.icon = icon
        self.title = title
        self.description = description
    }

    var body: some View {
        HStack(spacing: 16) {
            icon
                .renderingMode(.template)
                .resizable()
                .scaledToFit()
                .frame(width: 24, height: 24)
                .foregroundStyle(Color.brandMain)
                .frame(width: 40, height: 40)
                .background(Color.brandSub, in: RoundedRectangle(cornerRadius: Radius.r8))
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .typography(.body1_sb_16)
                    .foregroundStyle(Color.brandDarken500)
                Text(description)
                    .typography(.body4_r_14)
                    .foregroundStyle(Color.brandDarken400)
            }
        }
        .frame(maxWidth: 300, alignment: .leading)
        .padding(.horizontal, 8)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity)
        .background(Color.brandLighten100, in: RoundedRectangle(cornerRadius: Radius.r8))
        .accessibilityElement(children: .combine)
    }
}
