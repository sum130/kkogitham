//
//  Mappin.swift
//  Kkogitham
//

import SwiftUI

struct Mappin: View {

    enum Kind {
        case myLocation
        case single
        case multiple(count: Int)
    }

    private let kind: Kind

    init(_ kind: Kind) {
        self.kind = kind
    }

    var body: some View {
        switch kind {
        case .myLocation:
            Image("myLocation")
                .resizable()
                .frame(width: 60, height: 60)
                .accessibilityLabel("내 위치")

        case .single:
            pin
                .accessibilityLabel("캡슐")

        case .multiple(let count):
            pin
                .overlay(alignment: .topTrailing) {
                    badge(count)
                        .padding(.top, 1)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("캡슐 \(count)개")
        }
    }

    // MARK: - 핀

    private var pin: some View {
        Image("mappin")
            .resizable()
            .frame(width: 42, height: 46.453)
    }

    // MARK: - 개수 배지

    private func badge(_ count: Int) -> some View {
        Text(count > 99 ? "99+" : "\(count)")
            .typography(.body5_sb_12)
            .foregroundStyle(Color.brandMain)
            .padding(.horizontal, 4)
            .frame(minWidth: 16)
            .frame(height: 16)
            .background(Color.brandLighten100, in: Capsule())
    }
}
