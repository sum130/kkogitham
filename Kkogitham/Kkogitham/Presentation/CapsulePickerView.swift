//
//  CapsulePickerView.swift
//  Kkogitham
//

import SwiftUI

struct CapsulePickerView: View {
    let notes: [Note]
    let viewModel: NoteMapViewModel
    let onOpen: (Note) -> Void

    @State private var selectedID: UUID?
    @Environment(\.dismiss) private var dismiss

    private let orbSize: CGFloat = 220

    init(notes: [Note], viewModel: NoteMapViewModel, onOpen: @escaping (Note) -> Void) {
        self.notes = notes
        self.viewModel = viewModel
        self.onOpen = onOpen
        _selectedID = State(initialValue: notes.first?.id)
    }

    private var selectedNote: Note? {
        notes.first { $0.id == selectedID } ?? notes.first
    }

    var body: some View {
        VStack(spacing: 20) {
            HStack {
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark")
                        .font(.title3)
                        .foregroundStyle(.primary)
                        .padding(8)
                }
                .accessibilityLabel("닫기")
            }
            .padding(.horizontal, 16)

            Text("어떤 캡슐을\n열어볼까요?")
                .font(.title2.bold())
                .multilineTextAlignment(.center)

            carousel

            if let note = selectedNote {
                Text(dDayText(for: note))
                    .font(.title3.bold())
                    .foregroundStyle(Color.capsulePurple)
                pageIndicator
                Spacer(minLength: 0)
                // 위치 샘플은 시간이 지나면 판정에 못 쓰므로 주기적으로 다시 그린다
                TimelineView(.periodic(from: .now, by: 5)) { _ in bottomPanel(for: note) }
            }
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .task { await viewModel.refreshLocation() }
    }

    // MARK: 구슬

    private var carousel: some View {
        GeometryReader { proxy in
            ScrollView(.horizontal) {
                LazyHStack(spacing: 8) {
                    ForEach(notes, id: \.id) { note in
                        orb(for: note)
                            .scrollTransition { content, phase in
                                content
                                    .scaleEffect(phase.isIdentity ? 1 : 0.65)
                                    .opacity(phase.isIdentity ? 1 : 0.6)
                            }
                    }
                }
                .scrollTargetLayout()
            }
            .contentMargins(.horizontal, max(0, (proxy.size.width - orbSize) / 2), for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: $selectedID)
            .scrollIndicators(.hidden)
        }
        .frame(height: orbSize + 40)
    }

    private func orb(for note: Note) -> some View {
        CapsuleOrb(isLocked: false, size: orbSize, tint: tint(for: note))
            .overlay {
                if !viewModel.isReleased(note) {
                    Image(systemName: "lock")
                        .font(.title2)
                        .foregroundStyle(Color(.darkGray))
                        .frame(width: 60, height: 60)
                        .background(.white, in: Circle())
                }
            }
            .accessibilityLabel("\(note.placeName) 캡슐, \(dDayText(for: note))")
    }

    /// 저장된 색이 없어서 id로 골라, 같은 캡슐은 항상 같은 색이 되게 한다.
    private func tint(for note: Note) -> Color {
        let palette = [
            Color(red: 0.72, green: 0.68, blue: 0.95),
            Color(red: 0.95, green: 0.70, blue: 0.68),
            Color(red: 0.62, green: 0.86, blue: 0.84)
        ]
        return palette[Int(note.id.uuid.0) % palette.count]
    }

    private var pageIndicator: some View {
        HStack(spacing: 6) {
            if notes.count <= 10 {
                ForEach(notes, id: \.id) { note in
                    let isSelected = note.id == selectedNote?.id
                    Capsule()
                        .fill(isSelected ? Color.capsulePurple : Color(.systemGray3))
                        .frame(width: isSelected ? 20 : 8, height: 8)
                }
            } else if let index = notes.firstIndex(where: { $0.id == selectedNote?.id }) {
                Text("\(index + 1) / \(notes.count)")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: 아래 패널

    private func bottomPanel(for note: Note) -> some View {
        let state = viewModel.state(for: note)
        let isMeasuring = viewModel.locationStatus == .measuring

        return VStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("설정한 날짜")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(note.unlockDate.formatted(
                    .dateTime.year().month().day().weekday().locale(Locale(identifier: "ko_KR"))
                ))
                .font(.headline)
                Text(dayDescription(for: note))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.systemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))

            Button {
                onOpen(note)
                dismiss()
            } label: {
                Text(state.isAccessible ? "캡슐 열기" : isMeasuring ? "위치 확인 중" : "아직 열 수 없어요")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
            }
            .buttonStyle(.borderedProminent)
            .tint(.capsulePurple)
            .disabled(!state.isAccessible)

            // 날짜는 됐는데 못 여는 경우는 이유가 위치라면 다시 잴 수 있게 한다
            if viewModel.isReleased(note) && !state.isAccessible && !isMeasuring {
                Button("위치 새로고침") {
                    Task { await viewModel.refreshLocation() }
                }
                .font(.footnote)
                .tint(.capsulePurple)
            }
        }
        .padding(20)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 28))
    }

    private func dDayText(for note: Note) -> String {
        let days = viewModel.daysUntilRelease(for: note)
        if days > 0 { return "D-\(days)" }
        return days == 0 ? "D-DAY" : "D+\(-days)"
    }

    private func dayDescription(for note: Note) -> String {
        let days = viewModel.daysUntilRelease(for: note)
        if days > 0 { return "\(days)일 뒤에 열 수 있어요" }
        return days == 0 ? "오늘부터 열 수 있어요" : "열 수 있게 된 지 \(-days)일 지났어요"
    }
}
