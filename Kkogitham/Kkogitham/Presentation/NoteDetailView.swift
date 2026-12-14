//
//  NoteDetailView.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/9/26.
//

import SwiftUI
import UIKit

struct NoteDetailView: View {
    @State private var viewModel: UnlockViewModel
    @State private var isShowingBack = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    
    init(note: Note, repository: any NoteRepository, location: any LocationProviding) {
        _viewModel = State(initialValue: UnlockViewModel(note: note, repository: repository, location: location))
    }
    
    private var note: Note { viewModel.note }
    
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    Text(note.placeName.isEmpty ? "알 수 없는 장소" : note.placeName)
                        .font(.title2.bold())
                    
                    if viewModel.isOpen {
                        openedCard
                    } else {
                        lockedCard
                        actions
                    }
                }
                .padding()
            }
            .navigationTitle("쪽지")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("닫기") { dismiss() }
                }
            }
        }
        .sensoryFeedback(.success, trigger: viewModel.isOpen)
    }
    
    //MARK: 열린 상태
    
    private var openedCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("열렸어요", systemImage: "lock.open.fill")
                .font(.headline)
                .foregroundStyle(.green)

            FlippableCard(angle: isShowingBack ? 180 : 0) {
                frontFace
            } back: {
                backFace
            }
            .aspectRatio(1 / 1.3, contentMode: .fit)
            .onTapGesture { flip() }

            Button(action: flip) {
                Label(isShowingBack ? "앞면 보기" : "뒷면 보기", systemImage: "arrow.left.arrow.right")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)

            Label("묻은 날  \(note.createdAt.formatted(date: .long, time: .omitted))", systemImage: "calendar")
                .font(.caption)
                .foregroundStyle(.secondary)
            if let openedAt = note.unlockedAt {
                Label("연 날  \(openedAt.formatted(date: .long, time: .shortened))", systemImage: "envelope.open")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func flip() {
        withAnimation(.easeInOut(duration: 0.55)) { isShowingBack.toggle() }
    }

    @ViewBuilder
    private var frontFace: some View {
        Group {
            if let photoData = note.photoData {
                NotePhotoView(data: photoData, fill: true)
            } else {
                ZStack {
                    Color(.secondarySystemGroupedBackground)
                    Label("사진 없는 쪽지예요", systemImage: "photo")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    private var backFace: some View {
        VStack(alignment: .leading, spacing: 12) {
            ScrollView {
                Text(note.content)
                    .font(.body)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if !note.senderName.isEmpty {
                Divider()
                Text("From. \(note.senderName)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    //MARK: 잠긴 상태
    
    private struct Card {
        let icon: String
        let tint: Color
        let title: String
        let message: String
    }
    
    private var card: Card {
        let radius = Int(viewModel.unlockRadiusMeters)
        switch viewModel.status {
        case .idle:
            return Card(icon: "lock.fill", tint: .orange, title: "봉인된 쪽지예요", message: "쪽지를 묻은 장소 \(radius)m 안에서 [열어보기]를 눌러주세요")
            
            
        case .checking:
            return Card(icon: "location.fill", tint: .blue,
                        title: "위치를 확인하고 있어요",
                        message: "잠시만 기다려주세요. 최대 10초 정도 걸려요.")
        case .result(let state):
            switch state {
            case .beforeReleaseDate(let remaining):
                let date = note.unlockDate.formatted(date: .long, time: .omitted)
                return Card(icon: "hourglass", tint: .orange,
                            title: "아직 봉인된 쪽지예요",
                            message: "\(date) 이후에 열 수 있어요. (\(remainingText(remaining)))")
            case .needsLocationCheck:
                return Card(icon: "location.slash", tint: .gray,
                            title: "위치를 확인하지 못했어요",
                            message: "하늘이 트인 곳에서 잠시 후 다시 시도해주세요.")
            case .outOfRange(let distance):
                return Card(icon: "figure.walk", tint: .orange,
                            title: "아직 조금 멀어요",
                            message: "쪽지까지 약 \(distanceText(distance))예요. \(radius)m 안으로 들어오면 열 수 있어요.")
            case .insufficientAccuracy(let accuracy):
                return Card(icon: "antenna.radiowaves.left.and.right.slash", tint: .orange,
                            title: "위치 신호가 약해요",
                            message: "현재 오차가 약 \(Int(accuracy))m예요. 하늘이 트인 곳에서 다시 시도해주세요.")
            case .permissionDenied:
                return Card(icon: "location.slash.fill", tint: .red,
                            title: "위치 권한이 필요해요",
                            message: "쪽지가 있는 장소에 도착했는지 확인하려면 위치 권한이 필요해요. 설정에서 허용해주세요.")
            case .unlocked:
                return Card(icon: "lock.open.fill", tint: .green, title: "열렸어요", message: "")
            }
        }
    }
    
    private var lockedCard: some View {
        let card = self.card
        return VStack(spacing: 10) {
            Image(systemName: card.icon)
                .font(.largeTitle)
                .foregroundStyle(card.tint)
            Text(card.title)
                .font(.headline)
            Text(card.message)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
    
    @ViewBuilder
    private var actions: some View {
        if case .result(.beforeReleaseDate) = viewModel.status {
            EmptyView()
        } else {
            VStack(spacing: 10) {
                Button {
                    Task { await viewModel.check() }
                } label: {
                    if viewModel.isChecking {
                        HStack(spacing: 8) {
                            ProgressView()
                            Text("확인 중")
                        }
                        .frame(maxWidth: .infinity)
                    } else {
                        Text(hasResult ? "다시 시도" : "열어보기")
                            .frame(maxWidth: .infinity)
                    }
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(viewModel.isChecking)
                
                if case .result(.permissionDenied) = viewModel.status {
                    Button("설정 열기") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                    .buttonStyle(.bordered)
                }
            }
        }
    }
    
    private var hasResult: Bool {
        if case .result = viewModel.status { return true }
        return false
    }
    
    //MARK: 표시용 문자열
    
    private func remainingText(_ seconds: TimeInterval) -> String {
        let minutes = Int(seconds / 60)
        let days = minutes / (60 * 24)
        let hours = (minutes % (60 * 24)) / 60
        let mins = minutes % 60
        if days > 0 { return "\(days)일 \(hours)시간 후" }
        if hours > 0 { return "\(hours)시간 \(mins)분 후" }
        return "\(max(mins, 1))분 후"
    }
    
    private func distanceText(_ meters: Double) -> String {
        if meters >= 1000 { return String(format: "%.1fkm", meters / 1000) }
        return "\(Int(meters.rounded()))m"
    }
    
}
