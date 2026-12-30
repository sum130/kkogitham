//
//  NearbyBanner.swift
//  Kkogitham
//

import SwiftUI

struct NearbyBanner: View {
    private let title: String
    private let distanceMeters: Int
    private let onTap: () -> Void

    init(title: String, distanceMeters: Int, onTap: @escaping () -> Void) {
        self.title = title
        self.distanceMeters = distanceMeters
        self.onTap = onTap
    }

    private var capsuleMark: some View {
        Circle()
            .fill(Color.brandLighten100)
            .overlay(alignment: .bottom) {
                Color.brandMain.frame(height: 15)
            }
            .clipShape(Circle())
            .frame(width: 30, height: 30)
            .accessibilityHidden(true)
    }

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 8) {
                capsuleMark

                VStack(alignment: .leading, spacing: 4) {
                    Text("근처에 열 수 있는 캡슐이 있어요")
                        .typography(.label_m_14)
                        .foregroundStyle(Color.brandDarken500)

                    (Text("\(title) ･ ").foregroundStyle(Color.brandDarken400)
                     + Text(verbatim: "\(distanceMeters)m").foregroundStyle(Color.brandMain))
                        .typography(.body4_r_14)
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color.brandDarken500)
                    .frame(width: 18, height: 18)
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.brandSub, in: RoundedRectangle(cornerRadius: Radius.r8))
            .overlay(RoundedRectangle(cornerRadius: Radius.r8).strokeBorder(Color.brandMain, lineWidth: 1))
            .shadow(color: .black.opacity(0.06), radius: 12, y: 4)
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint("눌러서 캡슐을 확인해요")
    }
}
