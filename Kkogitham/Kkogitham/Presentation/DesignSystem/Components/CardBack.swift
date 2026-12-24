//
//  CardBack.swift
//  Kkogitham
//

import SwiftUI

struct CardBack: View {
    private let date: Date
    @Binding private var content: String
    @Binding private var author: String
    @Binding private var place: String
    private let isEditable: Bool

    static let characterLimit = 200
    static let authorLimit = 12
    static let placeLimit = 30

    /// 입력용
    init(date: Date, content: Binding<String>, author: Binding<String>, place: Binding<String>) {
        self.date = date
        self._content = content
        self._author = author
        self._place = place
        self.isEditable = true
    }

    /// 읽기용
    init(date: Date, content: String, author: String = "", place: String) {
        self.date = date
        self._content = .constant(content)
        self._author = .constant(author)
        self._place = .constant(place)
        self.isEditable = false
    }

    var body: some View {
        VStack(spacing: 20) {
            Text(Self.dateText(date))
                .typography(.head1_sb_24)
                .foregroundStyle(Color.brandDarken500)
                .frame(maxWidth: .infinity)

            VStack(spacing: 8) {
                VStack(spacing: 0) {
                    contentArea
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)

                    Text("\(content.count)/\(Self.characterLimit)")
                        .typography(.body4_r_14)
                        .foregroundStyle(Color.brandDarken400)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }

                placeInfo
            }
        }
        .padding(20)
        .background(Color.brandLighten100, in: RoundedRectangle(cornerRadius: Radius.r8))
    }

    @ViewBuilder
    private var contentArea: some View {
        if isEditable {
            TextEditor(text: $content)
                .typography(.body2_r_16)
                .foregroundStyle(Color.brandDarken400)
                .scrollContentBackground(.hidden)
                .padding(.horizontal, -5)
                .padding(.vertical, -8)
                .onChange(of: content) { _, newValue in
                    if newValue.count > Self.characterLimit {
                        content = String(newValue.prefix(Self.characterLimit))
                    }
                }
        } else {
            ScrollView {
                Text(content)
                    .typography(.body2_r_16)
                    .foregroundStyle(Color.brandDarken400)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private var placeInfo: some View {
        HStack(spacing: 8) {
            if isEditable {
                TextField("작성자", text: $author)
                    .fixedSize(horizontal: true, vertical: false)
                    .onChange(of: author) { _, newValue in
                        if newValue.count > Self.authorLimit {
                            author = String(newValue.prefix(Self.authorLimit))
                        }
                    }
                divider
            } else if !author.isEmpty {
                Text(author)
                divider
            }

            if isEditable {
                TextField("장소", text: $place)
                    .lineLimit(1)
                    .onChange(of: place) { _, newValue in
                        if newValue.count > Self.placeLimit {
                            place = String(newValue.prefix(Self.placeLimit))
                        }
                    }
                Text("에서")
            } else {
                Text("\(place)에서")
                    .lineLimit(1)
            }
        }
        .typography(.body2_r_16)
        .foregroundStyle(Color.brandDarken400)
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: 54)
        .background(Color.brandPrimary, in: RoundedRectangle(cornerRadius: Radius.r8))
    }

    private var divider: some View {
        Rectangle()
            .fill(Color.brandDarken400)
            .frame(width: 1, height: 14)
    }

    private static func dateText(_ date: Date) -> String {
        dateFormatter.string(from: date)
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.dateFormat = "M월 d일"
        return formatter
    }()
}
