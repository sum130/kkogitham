//
//  TagLabel.swift
//  Kkogitham
//

import SwiftUI

struct TagLabel: View {
    private let title: String

    init(_ title: String) {
        self.title = title
    }

    var body: some View {
        Text(title)
            .typography(.body5_sb_12)
            .foregroundStyle(Color.brandMain)
            .padding(.horizontal, 8)
            .padding(.vertical, 2)
            .background(Color.brandSub, in: Capsule())
    }
}
