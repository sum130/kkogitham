//
//  NoteMapCard.swift
//  Kkogitham
//

import SwiftUI

struct NoteMapCardSkeleton: View {
    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Circle()
                .fill(Color(.systemGray5))
                .frame(width: 64, height: 64)
            VStack(alignment: .leading, spacing: 10) {
                bar(width: 90)
                bar(width: 180)
                bar(width: 120)
                bar(width: 100)
            }
        }
        .modifier(FloatingCard())
        .accessibilityLabel("쪽지 정보를 불러오는 중")
    }

    private func bar(width: CGFloat) -> some View {
        Capsule()
            .fill(Color(.systemGray5))
            .frame(width: width, height: 12)
    }
}

private struct FloatingCard: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 20))
            .shadow(color: .black.opacity(0.1), radius: 10, y: 4)
    }
}
