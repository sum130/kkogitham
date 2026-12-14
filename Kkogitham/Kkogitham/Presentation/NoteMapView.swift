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
    /// 이 거리 안의 핀은 하나로 묶는다. 지도를 확대·축소할 때마다 다시 정한다.
    @State private var clusterRadiusMeters: Double = 30
    @State private var pickingCluster: NoteCluster?
    @Environment(\.openURL) private var openURL

    init(notes: [Note], location: any LocationProviding, onOpen: @escaping (Note) -> Void) {
        self.notes = notes
        self.onOpen = onOpen
        _viewModel = State(initialValue: NoteMapViewModel(location: location))
    }

    var body: some View {
        Map(position: $cameraPosition) {
            UserAnnotation { _ in userDot }

            ForEach(clusters) { cluster in
                if cluster.ids.count > 1 {
                    Annotation("", coordinate: coordinate(cluster.center)) {
                        clusterPin(cluster)
                    }
                } else if let note = notes.first(where: { $0.id == cluster.id }) {
                    Annotation(
                        note.placeName.isEmpty ? "알 수 없는 장소" : note.placeName,
                        coordinate: coordinate(Coordinate(latitude: note.latitude, longitude: note.longitude))
                    ) {
                        notePin(note)
                    }
                }
            }
        }
        .onMapCameraChange(frequency: .onEnd) { context in
            // 화면 세로의 약 6%(핀 하나 크기)를 미터로 바꾼 값. 위도 1도는 약 111km
            clusterRadiusMeters = max(10, context.region.span.latitudeDelta * 111_000 * 0.06)
        }
        .confirmationDialog(
            "어떤 캡슐을 열어볼까요?",
            isPresented: Binding(get: { pickingCluster != nil }, set: { if !$0 { pickingCluster = nil } }),
            titleVisibility: .visible,
            presenting: pickingCluster
        ) { cluster in
            ForEach(notes.filter { cluster.ids.contains($0.id) }) { note in
                Button(pickerTitle(for: note)) { selectedNoteID = note.id }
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

    // MARK: 핀

    private var clusters: [NoteCluster] {
        let points = viewModel.mapNotes(from: notes).map {
            ClusterPoint(id: $0.id, coordinate: Coordinate(latitude: $0.latitude, longitude: $0.longitude))
        }
        return NoteClusterer.cluster(points, radiusMeters: clusterRadiusMeters)
    }

    private func coordinate(_ value: Coordinate) -> CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: value.latitude, longitude: value.longitude)
    }

    private func notePin(_ note: Note) -> some View {
        Button {
            selectedNoteID = note.id
        } label: {
            CapsuleOrb(isLocked: !viewModel.isReleased(note), size: note.id == selectedNoteID ? 48 : 36)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(viewModel.isReleased(note) ? "열람일이 된 캡슐" : "아직 잠긴 캡슐")
    }

    private func clusterPin(_ cluster: NoteCluster) -> some View {
        Button {
            open(cluster)
        } label: {
            Text("\(cluster.ids.count)")
                .font(.subheadline.bold())
                .foregroundStyle(.primary)
                .frame(width: 40, height: 40)
                .background(Color(red: 0.83, green: 0.71, blue: 0.90), in: Circle())
                .overlay(Circle().stroke(.white, lineWidth: 3))
                .shadow(color: .black.opacity(0.18), radius: 6, y: 3)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("캡슐 \(cluster.ids.count)개")
    }

    /// 흩어져 있으면 확대해서 나누고, 거의 같은 자리면 목록에서 고른다.
    private func open(_ cluster: NoteCluster) {
        guard cluster.spreadMeters > 30 else {
            pickingCluster = cluster
            return
        }
        let meters = max(cluster.spreadMeters * 4, 100)
        withAnimation {
            cameraPosition = .region(MKCoordinateRegion(
                center: coordinate(cluster.center),
                latitudinalMeters: meters,
                longitudinalMeters: meters
            ))
        }
    }

    private func pickerTitle(for note: Note) -> String {
        let place = note.placeName.isEmpty ? "알 수 없는 장소" : note.placeName
        return "\(place) · \(note.createdAt.formatted(date: .numeric, time: .omitted))"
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

    // MARK: 근처 캡슐 배너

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
