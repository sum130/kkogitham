//
//  CardFront.swift
//  Kkogitham
//

import SwiftUI

struct CardFront: View {
    private let photo: UIImage?

    init(photoData: Data?) {
        self.photo = photoData.flatMap(UIImage.init(data:))
    }

    var body: some View {
        RoundedRectangle(cornerRadius: Radius.r8)
            .fill(Color.brandDarken100)
            .overlay {
                if let photo {
                    Image(uiImage: photo)
                        .resizable()
                        .scaledToFill()
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: Radius.r8))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(photo == nil ? "사진 없음" : "캡슐 사진")
    }
}

#Preview("CardFront") {
    CardFront(photoData: nil)
        .frame(width: 353, height: 480)
        .padding(24)
        .background(Color.brandPrimary)
}
