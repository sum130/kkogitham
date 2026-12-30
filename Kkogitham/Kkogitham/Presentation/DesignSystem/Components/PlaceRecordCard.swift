//
//  PlaceRecordCard.swift
//  Kkogitham
//

import SwiftUI

struct PlaceRecordCard: View {

    enum Content {
        case place(name: String, address: String?)
        case unregistered(address: String?)
    }

    private let content: Content
    private let onRecord: () -> Void

    init(_ content: Content, onRecord: @escaping () -> Void) {
        self.content = content
        self.onRecord = onRecord
    }

    var body: some View {
        VStack(spacing: 20) {
            info
                .frame(maxWidth: .infinity, alignment: .leading)

            PrimaryButton("기록하기", action: onRecord)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 16)
        .background(Color.brandLighten100, in: RoundedRectangle(cornerRadius: Radius.r8))
        .shadow(color: .black.opacity(0.1), radius: 20, y: 6)
    }

    private var info: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .typography(.body1_sb_16)
                .foregroundStyle(Color.brandDarken500)
                .lineLimit(2)

            if let subtitle {
                Text(subtitle)
                    .typography(.body4_r_14)
                    .foregroundStyle(Color.brandDarken400)
                    .lineLimit(2)
            }
        }
    }

    private var title: String {
        switch content {
        case .place(let name, _):         return name
        case .unregistered(let address):  return address ?? "현재 위치"
        }
    }

    private var subtitle: String? {
        switch content {
        case .place(_, let address): return address
        case .unregistered:          return "지도에 등록되지 않은 주소예요"
        }
    }
}
