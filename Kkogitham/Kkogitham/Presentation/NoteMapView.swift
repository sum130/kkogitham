//
//  NoteMapView.swift
//  Kkogitham
//

import SwiftUI
import MapKit

struct NoteMapView: View {
    let notes: [Note]
    let onOpen: (Note) -> Void
    let onRecord: (PlaceOption?) -> Void

    @State private var viewModel: NoteMapViewModel
    @State private var cameraPosition: MapCameraPosition = .userLocation(fallback: .automatic)
    @State private var selectedIDs: [UUID] = []
    @State private var scrolledNoteID: UUID?
    @State private var isPlaceCardsHidden = false
    @State private var clusterRadiusMeters: Double = 30

    init(
        notes: [Note],
        location: any LocationProviding,
        regionResolver: (any RegionNameResolving)? = nil,
        placeSuggester: (any PlaceSuggesting)? = nil,
        onRecord: @escaping (PlaceOption?) -> Void = { _ in },
        onOpen: @escaping (Note) -> Void
    ) {
        self.notes = notes
        self.onRecord = onRecord
        self.onOpen = onOpen
        _viewModel = State(initialValue: NoteMapViewModel(
            location: location, regionResolver: regionResolver, placeSuggester: placeSuggester
        ))
    }

    var body: some View {
        Map(position: $cameraPosition) {
            UserAnnotation { _ in Mappin(.myLocation) }

            ForEach(clusters) { cluster in
                if cluster.ids.count > 1 {
                    Annotation("", coordinate: coordinate(cluster.center), anchor: .bottom) {
                        clusterPin(cluster)
                    }
                } else if let note = notes.first(where: { $0.id == cluster.id }) {
                    Annotation(
                        note.placeName.isEmpty ? "알 수 없는 장소" : note.placeName,
                        coordinate: coordinate(Coordinate(latitude: note.latitude, longitude: note.longitude)),
                        anchor: .bottom
                    ) {
                        notePin(note)
                    }
                }
            }
        }
        .onMapCameraChange(frequency: .onEnd) { context in
            clusterRadiusMeters = max(10, context.region.span.latitudeDelta * 111_000 * 0.06)
        }
        .onTapGesture {
            selectedIDs = []
            isPlaceCardsHidden = true
        }
        .mapStyle(.standard(elevation: .flat, emphasis: .muted, pointsOfInterest: .excludingAll))
        .mapControls {}
        .tint(Color.brandMain)
        .overlay(alignment: .top) {
            TimelineView(.periodic(from: .now, by: 5)) { _ in statusArea }
        }
        .overlay(alignment: .bottom) {
            VStack(alignment: .trailing, spacing: 7) {
                if showsRefreshButton { refreshIconButton }
                cardArea
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.bottom, isCardVisible ? Self.cardBottomInset : Self.refreshButtonBottomInset)
        }
        .task { await viewModel.loadIfNeeded() }
    }

    // MARK: 선택한 캡슐

    private var selectedNotes: [Note] {
        guard !selectedIDs.isEmpty else { return [] }
        return viewModel.pickerOrder(notes.filter { selectedIDs.contains($0.id) })
    }

    private var currentSelectedNote: Note? {
        let selected = selectedNotes
        return selected.first { $0.id == scrolledNoteID } ?? selected.first
    }

    private func select(_ ids: [UUID]) {
        selectedIDs = ids
        scrolledNoteID = viewModel.pickerOrder(notes.filter { ids.contains($0.id) }).first?.id
        isPlaceCardsHidden = false
    }

    private static let placeCardSideSpace: CGFloat = 26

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
            select([note.id])
        } label: {
            Mappin(.single)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(viewModel.isReleased(note) ? "열람일이 된 캡슐" : "아직 잠긴 캡슐")
    }

    private func clusterPin(_ cluster: NoteCluster) -> some View {
        Button {
            open(cluster)
        } label: {
            Mappin(.multiple(count: cluster.ids.count))
        }
        .buttonStyle(.plain)
    }

    private func open(_ cluster: NoteCluster) {
        guard cluster.spreadMeters > 30 else {
            select(cluster.ids)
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

    // MARK: 하단 카드

    private static let cardBottomInset: CGFloat = 86
    private static let refreshButtonBottomInset: CGFloat = 65

    private var isCardVisible: Bool {
        if !selectedNotes.isEmpty { return true }
        return canShowPlaceCards
    }

    private var canShowPlaceCards: Bool {
        guard !isPlaceCardsHidden else { return false }
        switch viewModel.locationStatus {
        case .measured:  return true
        case .measuring: return viewModel.hasMeasuredLocation
        default:         return false
        }
    }

    private var showsRefreshButton: Bool {
        switch viewModel.locationStatus {
        case .idle:      return false
        case .measuring: return viewModel.hasMeasuredLocation
        default:         return true
        }
    }

    private var refreshIconButton: some View {
        Button {
            isPlaceCardsHidden = false
            Task { await viewModel.refreshLocation() }
            withAnimation { cameraPosition = .userLocation(fallback: .automatic) }
        } label: {
            Image("reload")
                .resizable()
                .frame(width: 67, height: 67)
                .offset(y: 2)
                .frame(width: 36, height: 36)
        }
        .buttonStyle(.plain)
        .padding(.trailing, 20)
        .accessibilityLabel("새로고침")
    }

    @ViewBuilder
    private var cardArea: some View {
        let selected = selectedNotes
        if selected.count == 1, let note = selected.first {
            TimelineView(.periodic(from: .now, by: 5)) { _ in
                selectedCard(for: note).padding(.horizontal, Self.placeCardSideSpace)
            }
        } else if selected.count > 1 {
            TimelineView(.periodic(from: .now, by: 5)) { _ in selectedCards(selected) }
        } else if canShowPlaceCards {
            placeCards
        }
    }

    private func selectedCards(_ selected: [Note]) -> some View {
        VStack(spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 8) {
                    ForEach(selected) { note in
                        selectedCard(for: note)
                            .containerRelativeFrame(.horizontal)
                            .id(note.id)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollPosition(id: $scrolledNoteID)
            .contentMargins(.horizontal, Self.placeCardSideSpace, for: .scrollContent)
            .scrollClipDisabled()
            .fixedSize(horizontal: false, vertical: true)
            .scrollTargetBehavior(.viewAligned)

            PageIndicator(
                count: selected.count,
                current: selected.firstIndex { $0.id == scrolledNoteID } ?? 0
            )
        }
    }

    private func selectedCard(for note: Note) -> some View {
        Group {
            if viewModel.locationStatus == .measuring && !viewModel.hasMeasuredLocation {
                NoteMapCardSkeleton()
            } else {
                Placecard(
                    viewModel.state(for: note).isAccessible ? .unlocked : .locked,
                    place: note.placeName.isEmpty ? "알 수 없는 장소" : note.placeName,
                    date: note.createdAt,
                    author: note.senderName,
                    onOpen: { onOpen(note) }
                )
            }
        }
    }

    private var placeCards: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: 9) {
                ForEach(viewModel.nearbyPlaces) { place in
                    PlaceRecordCard(.place(name: place.name, address: place.address)) {
                        onRecord(place)
                    }
                    .containerRelativeFrame(.horizontal)
                }
                PlaceRecordCard(.unregistered(address: viewModel.currentAddress)) {
                    onRecord(viewModel.currentAddress.map { PlaceOption(name: $0, address: nil) })
                }
                    .containerRelativeFrame(.horizontal)
            }
            .scrollTargetLayout()
        }
        .fixedSize(horizontal: false, vertical: true)
        .scrollTargetBehavior(.viewAligned)
        .contentMargins(.horizontal, Self.placeCardSideSpace, for: .scrollContent)
        .scrollClipDisabled()
        .id(viewModel.nearbyPlaces.map(\.id))
    }

    // MARK: 상단 안내

    @ViewBuilder
    private var statusArea: some View {
        VStack(spacing: 10) {
            if let regionName = viewModel.regionName {
                HeadLocation(regionName)
            }

            switch viewModel.locationStatus {
            case .idle, .measuring:
                Toast("현재 위치를 확인하고 있어요")

            case .measured:
                if let message = selectedNoteHint {
                    Toast(message)
                }
                if let note = viewModel.nearbyOpenableNote(in: notes) {
                    NearbyBanner(
                        title: note.placeName.isEmpty ? "알 수 없는 장소" : note.placeName,
                        distanceMeters: Int((viewModel.distanceMeters(to: note) ?? 0).rounded())
                    ) {
                        select([note.id])
                    }
                }

            case .failed:
                Toast("위치를 확인하지 못했어요. 다시 시도해 주세요")

            case .permissionDenied:
                Toast("위치 권한이 필요해요")
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }

    private var selectedNoteHint: String? {
        guard let note = currentSelectedNote else { return nil }
        return viewModel.unlockHint(for: note)
    }

}
