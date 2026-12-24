//
//  CapsuleView.swift
//  Kkogitham
//

import SwiftUI

struct CapsuleView: View {

    enum Status {
        case open
        case locked(daysLeft: Int)
    }

    private let status: Status

    init(_ status: Status) {
        self.status = status
    }

    var body: some View {
        ZStack {
            Image("capsule")
                .resizable()
                .scaledToFit()

            if case let .locked(daysLeft) = status {
                dDayChip(daysLeft)
            }
        }
        .frame(width: 200, height: 200)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private func dDayChip(_ daysLeft: Int) -> some View {
        Text("D-\(daysLeft)")
            .typography(.body1_sb_16)
            .foregroundStyle(Color.brandLighten100)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Color.brandDarken500.opacity(0.6), in: Capsule())
    }

    private var accessibilityText: String {
        switch status {
        case .open:                    return "열린 캡슐"
        case .locked(let daysLeft):    return "잠긴 캡슐, \(daysLeft)일 남음"
        }
    }
}
