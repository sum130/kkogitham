//
//  NoteMapView.swift
//  Kkogitham
//

import SwiftUI
import MapKit
import UIKit

struct NoteMapView: View {
    let notes: [Note]
    let onOpen: (Note) -> Void

    @State private var viewModel: NoteMapViewModel
    @State private var cameraPosition: MapCameraPosition = .userLocation(fallback: .automatic)
    @State private var selectedNoteID: UUID?
    @Environment(\.openURL) private var openURL

    init(notes: [Note], location: any LocationProviding, onOpen: @escaping (Note) -> Void) {
        self.notes = notes
        self.onOpen = onOpen
        _viewModel = State(initialValue: NoteMapViewModel(location: location))
    }

    var body: some View {
        Map(position: $cameraPosition) {
            UserAnnotation { _ in userDot }

            ForEach(viewModel.mapNotes(from: notes)) { note in
                Annotation(
                    note.placeName.isEmpty ? "알 수 없는 장소" : note.placeName,
                    coordinate: CLLocationCoordinate2D(latitude: note.latitude, longitude: note.longitude)
                ) {
                    Button {
                        selectedNoteID = note.id
                    } label: {
                        CapsuleOrb(isLocked: !viewModel.isReleased(note), size: note.id == selectedNoteID ? 48 : 36)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(viewModel.isReleased(note) ? "열람일이 된 캡슐" : "아직 잠긴 캡슐")
                }
            }
        }
        .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll))
        .mapControls {
            MapUserLocationButton()
            MapCompass()
        }
        .tint(.capsulePurple)
        .safeAreaInset(edge: .top) {
            TimelineView(.periodic(from: .now, by: 5)) { _ in statusArea }
        }
        .safeAreaInset(edge: .bottom) {
            TimelineView(.periodic(from: .now, by: 5)) { _ in cardArea }
        }
        .task { await viewModel.refreshLocation() }
    }

    private var userDot: some View {
        ZStack {
            Circle()
                .fill(Color.capsulePurple.opacity(0.18))
                .frame(width: 48, height: 48)
            Circle()
                .fill(Color.capsulePurple)
                .stroke(.white, lineWidth: 3)
                .frame(width: 18, height: 18)
        }
        .accessibilityLabel("내 위치")
    }

    // MARK: 하단 카드

    @ViewBuilder
    private var cardArea: some View {
        if let note = viewModel.mapNotes(from: notes).first(where: { $0.id == selectedNoteID }) {
            Group {
                if viewModel.locationStatus == .measuring {
                    NoteMapCardSkeleton()
                } else {
                    NoteMapCard(
                        note: note,
                        state: viewModel.state(for: note),
                        distanceMeters: viewModel.distanceMeters(to: note),
                        daysUntilRelease: viewModel.daysUntilRelease(for: note),
                        onOpen: { onOpen(note) },
                        onClose: { selectedNoteID = nil }
                    )
                }
            }
            .padding(.horizontal, 16)
        }
    }

    // MARK: 근처 켑슐 배너

    private func nearbyBanner(for note: Note) -> some View {
        Button {
            selectedNoteID = note.id
        } label: {
            HStack(spacing: 12) {
                CapsuleOrb(isLocked: false, size: 44)
                VStack(alignment: .leading, spacing: 2) {
                    Text("근처에 열 수 있는 캡슐이 있어요")
                        .font(.subheadline.bold())
                    Text("\(note.placeName.isEmpty ? "알 수 없는 장소" : note.placeName) · \(Int((viewModel.distanceMeters(to: note) ?? 0).rounded()))m")
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                Image(systemName: "chevron.right")
            }
            .foregroundStyle(.primary)
            .padding(14)
            .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 20))
            .shadow(color: .black.opacity(0.1), radius: 10, y: 4)
        }
        .buttonStyle(.plain)
    }

    // MARK: 상단 안내

    @ViewBuilder
    private var statusArea: some View {
        VStack(spacing: 10) {
            switch viewModel.locationStatus {
            case .idle, .measuring:
                HStack(spacing: 8) {
                    ProgressView()
                    Text("현재 위치를 확인하고 있어요")
                }
                .modifier(FloatingPill())

            case .measured:
                if let note = viewModel.nearbyOpenableNote(in: notes) {
                    nearbyBanner(for: note)
                }
                refreshButton(title: "새로고침")

            case .failed:
                errorBanner("위치를 확인하지 못했어요. 다시 시도해 주세요")
                refreshButton(title: "다시 시도")

            case .permissionDenied:
                errorBanner("위치 권한이 필요해요")
                Button("설정 열기") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
                .modifier(FloatingPill())
                refreshButton(title: "다시 시도")
            }
        }
        .font(.footnote.weight(.medium))
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private func errorBanner(_ message: String) -> some View {
        Label(message, systemImage: "exclamationmark.circle")
            .foregroundStyle(Color(red: 0.65, green: 0.15, blue: 0.13))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
            .background(Color(red: 0.98, green: 0.86, blue: 0.84), in: RoundedRectangle(cornerRadius: 12))
    }

    private func refreshButton(title: String) -> some View {
        Button {
            Task { await viewModel.refreshLocation() }
        } label: {
            HStack(spacing: 6) {
                Text(title)
                Image(systemName: "arrow.clockwise")
            }
        }
        .modifier(FloatingPill())
    }
}

/// 지도 위에 떠 있는 캡슐
private struct FloatingPill: ViewModifier {
    func body(content: Content) -> some View {
        content
            .foregroundStyle(.primary)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(Color(.systemBackground), in: Capsule())
            .shadow(color: .black.opacity(0.1), radius: 8, y: 3)
    }
}
