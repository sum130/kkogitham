//
//  CardFront.swift
//  Kkogitham
//

import SwiftUI

struct CardFront: View {

    enum Content {
        case photo(Data)
        case addPrompt(onAdd: () -> Void)
        case noPhoto
    }

    private let content: Content
    private let photo: UIImage?
    
    init(_ content: Content) {
        self.content = content
        if case let .photo(data) = content {
            self.photo = UIImage(data: data)
        } else {
            self.photo = nil
        }
    }

    var body: some View {
        Group {
            switch content {
            case .photo:
                if let photo {
                    photoView(photo)
                } else {
                    defaultArt
                }
            case .addPrompt(let onAdd):
                addPrompt(onAdd: onAdd)
            case .noPhoto:
                defaultArt
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: Radius.r8))
    }

    // MARK: - 사진

    private func photoView(_ photo: UIImage) -> some View {
        Color.brandDarken100
            .overlay {
                Image(uiImage: photo)
                    .resizable()
                    .scaledToFill()
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("캡슐 사진")
    }

    // MARK: - 기본 그림 (사진 없음)

    private var defaultArt: some View {
        Color.clear
            .overlay {
                Image("card_default")
                    .resizable()
                    .scaledToFill()
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("사진 없음")
    }

    // MARK: - 사진 추가 안내 (사진 넣기 전)

    private func addPrompt(onAdd: @escaping () -> Void) -> some View {
        Color.brandLighten100
            .overlay {
                VStack(spacing: 20) {
                    VStack(spacing: 8) {
                        Text("사진을 추가해보세요")
                            .typography(.head1_sb_24)
                            .foregroundStyle(Color.brandDarken500)

                        Text("글만으로도 보관할 수 있어요")
                            .typography(.body2_r_16)
                            .foregroundStyle(Color.brandDarken400)
                    }
                    .multilineTextAlignment(.center)

                    addButton(action: onAdd)
                }
                .offset(y: -36)
            }
    }

    private func addButton(action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Circle()
                .fill(Color.brandDarken300)
                .frame(width: 40, height: 40)
                .overlay {
                    Image("추가")
                        .renderingMode(.template)
                        .resizable()
                        .frame(width: 24, height: 24)
                        .foregroundStyle(Color.brandLighten100)
                }
                .frame(width: TouchPoint.large, height: TouchPoint.large)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("사진 추가")
    }
}
