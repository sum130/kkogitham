//
//  ArchiveItem.swift
//  Kkogitham
//

import SwiftUI

struct ArchiveItem: View {

    enum Status {
        case open
        case locked(daysLeft: Int)
    }

    private let status: Status
    private let place: String
    private let author: String
    private let onDelete: () -> Void

    init(_ status: Status, place: String, author: String = "", onDelete: @escaping () -> Void) {
        self.status = status
        self.place = place
        self.author = author
        self.onDelete = onDelete
    }

    var body: some View {
        ZStack(alignment: .top) {
            content
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(accessibilityText)

            deleteButton
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
        }
        .frame(width: 173, height: 140)
        .background(Color.brandLighten100, in: RoundedRectangle(cornerRadius: Radius.r8))
    }

    // MARK: - 캡슐과 문구

    private var content: some View {
        ZStack(alignment: .top) {
            capsule
                .padding(.top, 20)

            caption
                .padding(.top, 108)
                .padding(.horizontal, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private var capsule: some View {
        ZStack {
            Image("capsule")
                .resizable()
                .scaledToFit()

            if case let .locked(daysLeft) = status {
                dDayChip(daysLeft)
            }
        }
        .frame(width: 80, height: 80)
    }

    private func dDayChip(_ daysLeft: Int) -> some View {
        Text("D-\(daysLeft)")
            .typography(.body5_sb_12)
            .foregroundStyle(Color.brandLighten100)
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .background(Color.brandDarken500.opacity(0.6), in: Capsule())
    }

    private var caption: some View {
        HStack(spacing: 4) {
            Text(place)
                .lineLimit(1)

            if !author.isEmpty {
                Rectangle()
                    .fill(Color.brandDarken400)
                    .frame(width: 1, height: 10)

                Text(author)
                    .lineLimit(1)
            }
        }
        .typography(.body4_r_14)
        .foregroundStyle(Color.brandDarken400)
    }

    // MARK: - 삭제 버튼
    
    private var deleteButton: some View {
        Button(action: onDelete) {
            Image("삭제")
                .resizable()
                .frame(width: 12, height: 12)
                .padding(.top, 6)
                .padding(.trailing, 6)
                .frame(width: TouchPoint.large, height: TouchPoint.large, alignment: .topTrailing)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("삭제")
    }

    private var accessibilityText: String {
        let who = author.isEmpty ? place : "\(place), \(author)"
        switch status {
        case .open:                 return "열린 캡슐, \(who)"
        case .locked(let daysLeft): return "잠긴 캡슐, \(daysLeft)일 남음, \(who)"
        }
    }
}
