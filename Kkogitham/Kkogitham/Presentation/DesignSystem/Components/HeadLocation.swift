//
//  HeadLocation.swift
//  Kkogitham
//

import SwiftUI

struct HeadLocation: View {
    private let name: String

    init(_ name: String) {
        self.name = name
    }

    var body: some View {
        Text(name)
            .typography(.body1_sb_16)
            .foregroundStyle(Color.brandDarken500)
            .lineLimit(2)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(minWidth: 200)
            .background(Color.brandLighten100, in: Capsule())
    }
}
