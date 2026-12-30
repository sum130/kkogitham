//
//  DropComposeView.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/11/26.
//

import SwiftUI
import PhotosUI
import UIKit

struct DropComposeView: View {
    private enum Field: Hashable { case place, content, sender }
    private enum Side { case front, back }

    @State private var viewModel: DropComposeViewModel
    @State private var side: Side = .front
    @State private var pickerItem: PhotosPickerItem?
    @State private var isDatePickerPresented = false
    @State private var isDiscardDialogPresented = false
    @FocusState private var focus: Field?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    private let onSaved: () -> Void

    init(
        repository: any NoteRepository,
        location: any LocationProviding,
        initialPlaceName: String = "",
        onSaved: @escaping () -> Void = {}
    ) {
        self.onSaved = onSaved
        _viewModel = State(initialValue: DropComposeViewModel(repository: repository, location: location, initialPlaceName: initialPlaceName))
    }

    var body: some View {
        NavigationStack {
            GeometryReader { proxy in
                let cardWidth = max(proxy.size.width - 32, 200)
                // 카드 아래 안내 영역(위치 상태 등)을 남기고, 키보드가 올라오면 카드가 함께 줄어든다
                let cardHeight = max(320, min(cardWidth * 1.3, proxy.size.height - 130))

                ScrollView {
                    VStack(spacing: 14) {
                        FlippableCard(angle: side == .front ? 0 : 180) {
                            frontFace
                        } back: {
                            backFace
                        }
                        .frame(width: cardWidth, height: cardHeight)

                        statusArea
                            .frame(width: cardWidth, alignment: .leading)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                }
                .scrollDismissesKeyboard(.interactively)
            }
            .background(Color(.systemGroupedBackground).ignoresSafeArea())
            .safeAreaInset(edge: .bottom, spacing: 0) { bottomBar }
            .navigationTitle("쪽지 묻기")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("취소") {
                        if viewModel.hasInput {
                            isDiscardDialogPresented = true
                        } else {
                            dismiss()
                        }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        focus = nil
                        Task { if await viewModel.save() { onSaved(); dismiss() } }
                    } label: {
                        if viewModel.isSaving {
                            ProgressView()
                        } else {
                            Text("저장")
                        }
                    }
                    .disabled(!viewModel.canSave)
                }
            }
            .confirmationDialog("작성 중인 쪽지를 버릴까요?", isPresented: $isDiscardDialogPresented, titleVisibility: .visible) {
                Button("버리기", role: .destructive) { dismiss() }
                Button("계속 쓰기", role: .cancel) {}
            }
            .sheet(isPresented: $isDatePickerPresented) { datePickerSheet }
            .task { await viewModel.measureLocation() }
            .task {
                // 화면이 뜬 뒤 키보드가 올라오도록 약간 늦춘다
                try? await Task.sleep(nanoseconds: 350_000_000)
                focus = .place
            }
            .onChange(of: viewModel.content) { _, _ in viewModel.clampInputs() }
            .onChange(of: viewModel.placeName) { _, _ in viewModel.clampInputs() }
            .onChange(of: viewModel.senderName) { _, _ in viewModel.clampInputs() }
            .onChange(of: pickerItem) { _, item in
                guard let item else { return }
                Task {
                    let data = try? await item.loadTransferable(type: Data.self)
                    await viewModel.setPhoto(data)
                    pickerItem = nil
                }
            }
        }
    }

    // MARK: 뒤집기

    private func flip() {
        let target: Side = side == .front ? .back : .front
        focus = target == .back ? .content : .place
        withAnimation(.easeInOut(duration: 0.55)) { side = target }
    }

    private func flipChip(title: String) -> some View {
        Button(action: flip) {
            Label(title, systemImage: "arrow.left.arrow.right")
                .font(.caption.bold())
                .foregroundStyle(.primary)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(.ultraThinMaterial, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    // MARK: 앞면 (사진 + 장소 + 날짜)

    private var frontFace: some View {
        ZStack {
            photoBackground

            VStack(spacing: 0) {
                HStack(alignment: .top) {
                    if viewModel.photoData != nil {
                        Button {
                            viewModel.removePhoto()
                        } label: {
                            Image(systemName: "xmark")
                                .font(.caption.bold())
                                .foregroundStyle(.primary)
                                .frame(width: 30, height: 30)
                                .background(.ultraThinMaterial, in: Circle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("사진 삭제")
                    }
                    Spacer()
                    flipChip(title: "뒷면 쓰기")
                }
                .padding(12)

                Spacer()

                frontCaption
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.08), radius: 10, y: 4)
    }

    @ViewBuilder
    private var photoBackground: some View {
        if let data = viewModel.photoData {
            NotePhotoView(data: data, fill: true)
        } else {
            PhotosPicker(selection: $pickerItem, matching: .images) {
                ZStack {
                    LinearGradient(
                        colors: [Color(red: 0.36, green: 0.30, blue: 0.45), Color(red: 0.20, green: 0.22, blue: 0.35)],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    VStack(spacing: 8) {
                        if viewModel.isProcessingPhoto {
                            ProgressView().tint(.white)
                            Text("사진을 준비하고 있어요")
                        } else {
                            Image(systemName: "photo.badge.plus").font(.largeTitle)
                            Text("사진 추가")
                        }
                    }
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.85))
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .buttonStyle(.plain)
            .disabled(viewModel.isProcessingPhoto)
        }
    }

    private var frontCaption: some View {
        VStack(alignment: .leading, spacing: 6) {
            TextField(
                "",
                text: $viewModel.placeName,
                prompt: Text("장소 이름").foregroundStyle(.white.opacity(0.6))
            )
            .font(.title3.bold())
            .foregroundStyle(.white)
            .focused($focus, equals: .place)
            .submitLabel(.next)
            .onSubmit { flip() }

            Button {
                focus = nil
                isDatePickerPresented = true
            } label: {
                Label("\(viewModel.unlockDate.formatted(date: .long, time: .omitted)) 이후", systemImage: "calendar")
                    .font(.footnote)
                    .foregroundStyle(.white.opacity(0.9))
            }
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
        .padding(.top, 48)
        .background(
            LinearGradient(colors: [.clear, .black.opacity(0.6)], startPoint: .top, endPoint: .bottom)
        )
    }

    // MARK: 뒷면 (쪽지 + 보내는 사람 + 장소)

    private var backFace: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("쪽지")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                Spacer()
                flipChip(title: "앞면 보기")
            }
            .padding(.bottom, 8)

            TextEditor(text: $viewModel.content)
                .scrollContentBackground(.hidden)
                .focused($focus, equals: .content)
                .overlay(alignment: .topLeading) {
                    if viewModel.content.isEmpty {
                        Text("남길 비밀 쪽지를 적어주세요")
                            .foregroundStyle(.tertiary)
                            .padding(.top, 8)
                            .padding(.leading, 5)
                            .allowsHitTesting(false)
                    }
                }

            Text("\(viewModel.content.count)/\(NoteDraftValidator.maxContentLength)")
                .font(.caption)
                .foregroundStyle(viewModel.content.count >= NoteDraftValidator.maxContentLength ? .orange : .secondary)
                .frame(maxWidth: .infinity, alignment: .trailing)

            Divider().padding(.vertical, 8)

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("From.")
                    .foregroundStyle(.secondary)
                TextField("보내는 사람", text: $viewModel.senderName)
                    .focused($focus, equals: .sender)
                    .submitLabel(.done)
                    .frame(minWidth: 64)
                    .layoutPriority(1)
                Spacer(minLength: 8)
                Text("‘\(viewModel.placeLabel)’에서")
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            .font(.subheadline)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .shadow(color: .black.opacity(0.08), radius: 10, y: 4)
    }

    // MARK: 카드 아래 안내

    private var statusArea: some View {
        VStack(alignment: .leading, spacing: 8) {
            locationRow

            if let error = viewModel.photoError {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
            }
            if let error = viewModel.saveError {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
            }

            #if DEBUG
            Toggle("(DEBUG) 오늘부터 열람 가능", isOn: $viewModel.allowsSameDayUnlock)
                .font(.footnote)
                .onChange(of: viewModel.allowsSameDayUnlock) { _, _ in
                    viewModel.unlockDate = viewModel.earliestUnlockDate
                }
            #endif
        }
        .padding(.horizontal, 4)
    }

    @ViewBuilder
    private var locationRow: some View {
        switch viewModel.locationStatus {
        case .measuring:
            HStack(spacing: 8) {
                ProgressView()
                Text("현재 위치를 측정하고 있어요")
            }
            .font(.footnote)
            .foregroundStyle(.secondary)

        case .measured(let sample):
            let accuracy = Int(sample.horizontalAccuracy.rounded())
            if viewModel.isLocationReady {
                Label("지금 이 위치에 묻어요 · 오차 약 \(accuracy)m", systemImage: "mappin.and.ellipse")
                    .font(.footnote)
                    .foregroundStyle(.green)
            } else {
                VStack(alignment: .leading, spacing: 2) {
                    Label("위치 신호가 약해요 · 오차 약 \(accuracy)m", systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text("하늘이 트인 곳에서 다시 측정해주세요.")
                        .foregroundStyle(.secondary)
                }
                .font(.footnote)
            }

        case .permissionDenied:
            VStack(alignment: .leading, spacing: 6) {
                Label("위치 권한이 필요해요", systemImage: "location.slash.fill")
                    .foregroundStyle(.red)
                Button("설정 열기") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
            }
            .font(.footnote)

        case .failed:
            Label("위치를 확인하지 못했어요. 다시 측정해주세요.", systemImage: "location.slash")
                .font(.footnote)
                .foregroundStyle(.orange)
        }
    }

    // MARK: 날짜 선택 시트

    private var datePickerSheet: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 8) {
                DatePicker(
                    "열람 가능일",
                    selection: $viewModel.unlockDate,
                    in: viewModel.earliestUnlockDate...,
                    displayedComponents: .date
                )
                .datePickerStyle(.graphical)

                Text("이 날짜 이후에, 이 장소에 도착하면 열 수 있어요.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Spacer()
            }
            .padding()
            .navigationTitle("열람 가능일")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { isDatePickerPresented = false }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    // MARK: 키보드 위 하단 바

    private var bottomBar: some View {
        HStack(spacing: 20) {
            PhotosPicker(selection: $pickerItem, matching: .images) {
                Label(viewModel.photoData == nil ? "사진 추가" : "사진 변경", systemImage: "photo")
            }
            .disabled(viewModel.isProcessingPhoto)

            Button {
                Task { await viewModel.measureLocation() }
            } label: {
                Label("다시 측정", systemImage: "location")
            }
            .disabled(viewModel.locationStatus == .measuring)

            Spacer()

            if focus != nil {
                Button {
                    focus = nil
                } label: {
                    Image(systemName: "keyboard.chevron.compact.down")
                }
                .accessibilityLabel("키보드 내리기")
            }
        }
        .font(.subheadline)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.bar)
        .overlay(alignment: .top) { Divider() }
    }
}
