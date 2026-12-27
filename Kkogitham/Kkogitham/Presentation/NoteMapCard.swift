//
//  NoteMapCard.swift
//  Kkogitham
//

import SwiftUI

struct NoteMapCard: View {
    let note: Note
    let state: NoteState
    let distanceMeters: Double?
    let daysUntilRelease: Int
    let onOpen: () -> Void
    let onClose: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            CapsuleOrb(isLocked: !state.isAccessible, size: 64)

            VStack(alignment: .leading, spacing: 4) {
                Text(headerText)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(note.placeName.isEmpty ? "알 수 없는 장소" : note.placeName)
                    .font(.headline)
                    .lineLimit(1)
                Text(statusText)
                    .font(.footnote)
                    .foregroundStyle(state.isAccessible ? Color.green : .secondary)

                Button(action: onOpen) {
                    Text(state.isAccessible ? "캡슐 열기" : "아직 열 수 없어요")
                        .font(.footnote.bold())
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(Color.brandMain)
                .disabled(!state.isAccessible)
                .padding(.top, 4)
            }
        }
        .modifier(FloatingCard())
        .overlay(alignment: .topTrailing) {
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .padding(14)
            }
            .accessibilityLabel("카드 닫기")
        }
    }

    private var headerText: String {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: note.createdAt)
        let date = String(format: "%d.%02d.%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
        return joined(date, note.senderName.isEmpty ? nil : note.senderName)
    }

    private var statusText: String {
        switch state {
        case .unlocked:
            return joined("지금 열 수 있어요", distanceText)
        case .beforeReleaseDate:
            return joined("D-\(daysUntilRelease)", distanceText.map { "\($0) 떨어져 있어요" })
        case .outOfRange:
            return distanceText.map { "\($0) 떨어져 있어요" } ?? "아직 조금 멀어요"
        case .insufficientAccuracy:
            return "위치 신호가 약해요. 새로고침해 주세요"
        case .needsLocationCheck:
            return "위치를 새로고침해 주세요"
        case .permissionDenied:
            return "위치 권한이 필요해요"
        }
    }

    private var distanceText: String? {
        guard let meters = distanceMeters else { return nil }
        if meters >= 1000 { return String(format: "%.1fkm", meters / 1000) }
        return "\(Int(meters.rounded()))m"
    }

    private func joined(_ first: String, _ second: String?) -> String {
        [first, second].compactMap { $0 }.joined(separator: " · ")
    }
}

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
