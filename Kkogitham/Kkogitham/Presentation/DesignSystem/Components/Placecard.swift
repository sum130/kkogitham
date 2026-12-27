//
//  Placecard.swift
//  Kkogitham
//

import SwiftUI

struct Placecard: View {

    enum Status {
        case locked
        case unlocked
    }

    private let status: Status
    private let category: String?
    private let place: String
    private let date: Date
    private let author: String
    private let image: Image?
    private let onOpen: () -> Void

    init(
        _ status: Status,
        category: String? = nil,
        place: String,
        date: Date,
        author: String,
        image: Image? = nil,
        onOpen: @escaping () -> Void
    ) {
        self.status = status
        self.category = category
        self.place = place
        self.date = date
        self.author = author
        self.image = image
        self.onOpen = onOpen
    }

    var body: some View {
        VStack(spacing: 8) {
            HStack(alignment: .top, spacing: 20) {
                info
                    .frame(maxWidth: .infinity, alignment: .leading)
                statusImage
            }

            PrimaryButton(buttonTitle, action: onOpen)
                .disabled(status == .locked)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 16)
        .background(Color.brandLighten100, in: RoundedRectangle(cornerRadius: Radius.r8))
        .shadow(color: .black.opacity(0.1), radius: 20, y: 6)
    }

    // MARK: - 장소 정보

    private var info: some View {
        VStack(alignment: .leading, spacing: 4) {
            VStack(alignment: .leading, spacing: 2) {
                if let category, !category.isEmpty {
                    TagLabel(category)
                }

                Text(place)
                    .typography(.body1_sb_16)
                    .foregroundStyle(Color.brandDarken500)
                    .lineLimit(1)
            }

            dateAndAuthor
        }
    }

    /// 날짜 | 작성자
    private var dateAndAuthor: some View {
        HStack(spacing: 4) {
            Text(Self.dateFormatter.string(from: date))

            Rectangle()
                .fill(Color.brandDarken400)
                .frame(width: 1, height: 10)

            Text(author)
                .lineLimit(1)
        }
        .typography(.body4_r_14)
        .foregroundStyle(Color.brandDarken400)
    }

    private var statusImage: some View {
        Group {
            if let image {
                image
                    .resizable()
                    .scaledToFill()
                    .frame(width: 80, height: 80)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.r8))
            } else {
                Image(status == .locked ? "placecard_close" : "placecard_open")
                    .resizable()
                    .frame(width: 80, height: 80)
            }
        }
        .accessibilityHidden(true)
    }

    private var buttonTitle: String {
        switch status {
        case .locked:   return "아직 열 수 없어요"
        case .unlocked: return "열람 가능해요"
        }
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "yyyy.MM.dd"
        return formatter
    }()
}
