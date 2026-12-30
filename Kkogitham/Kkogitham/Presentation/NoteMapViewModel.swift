//
//  NoteMapViewModel.swift
//  Kkogitham
//

import Foundation
import Observation

@MainActor
@Observable
final class NoteMapViewModel {
    enum LocationStatus: Equatable {
        case idle
        case measuring
        case measured(LocationSample)
        case permissionDenied
        case failed
    }

    private(set) var locationStatus: LocationStatus = .idle
    private(set) var hasMeasuredLocation = false
    private(set) var regionName: String?
    /// 캡슐을 남길 수 있는 주변 가게(가까운 순). 못 찾으면 빈 배열
    private(set) var nearbyPlaces: [PlaceOption] = []
    private(set) var currentAddress: String?

    @ObservationIgnored private var didLoad = false
    @ObservationIgnored private let location: any LocationProviding
    @ObservationIgnored private let regionResolver: (any RegionNameResolving)?
    @ObservationIgnored private let placeSuggester: (any PlaceSuggesting)?
    @ObservationIgnored private let evaluator: UnlockEvaluator
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let permissionPromptTimeout: TimeInterval

    init(
        location: any LocationProviding,
        regionResolver: (any RegionNameResolving)? = nil,
        placeSuggester: (any PlaceSuggesting)? = nil,
        evaluator: UnlockEvaluator? = nil,
        calendar: Calendar = .current,
        now: @escaping () -> Date = { Date() },
        permissionPromptTimeout: TimeInterval = 30
    ) {
        self.location = location
        self.regionResolver = regionResolver
        self.placeSuggester = placeSuggester
        self.evaluator = evaluator ?? UnlockEvaluator()
        self.calendar = calendar
        self.now = now
        self.permissionPromptTimeout = permissionPromptTimeout
    }

    @ObservationIgnored private var frozen: (sample: LocationSample, at: Date)?

    private var currentSample: LocationSample? {
        if case .measured(let sample) = locationStatus { return sample }
        return nil
    }

    private var evaluationBasis: (sample: LocationSample?, now: Date) {
        if locationStatus == .measuring, let frozen { return (frozen.sample, frozen.at) }
        return (currentSample, now())
    }

    // MARK: 위치

    func loadIfNeeded() async {
        guard !didLoad else { return }
        didLoad = true
        await refreshLocation()
    }

    func refreshLocation() async {
        guard locationStatus != .measuring else { return }
        if let sample = currentSample { frozen = (sample, now()) }
        locationStatus = .measuring

        guard await location.ensureWhenInUsePermission(timeout: permissionPromptTimeout) else {
            locationStatus = .permissionDenied
            return
        }
        if let sample = await location.requestFreshSample() {
            locationStatus = .measured(sample)
            hasMeasuredLocation = true
            await updateRegionName(at: sample.coordinate)
            if let regionResolver {
                currentAddress = await regionResolver.addressLine(at: sample.coordinate)
            }
            await updateNearbyPlaces(at: sample.coordinate)
        } else {
            locationStatus = .failed
        }
    }

    private func updateRegionName(at coordinate: Coordinate) async {
        guard let regionResolver else { return }
        if let name = await regionResolver.regionName(at: coordinate) {
            regionName = name
        }
    }

    static let maxNearbyPlaces = 5

    private func updateNearbyPlaces(at coordinate: Coordinate) async {
        guard let placeSuggester else { return }
        let radius = GeofencePolicy.provisional.unlockRadiusMeters
        let candidates = await placeSuggester.nearbyPlaces(around: coordinate, radiusMeters: radius)
        nearbyPlaces = NearestPlacePicker
            .rankedPlaces(among: candidates, around: coordinate, withinMeters: radius, limit: Self.maxNearbyPlaces)
            .map {
                PlaceOption(
                    name: PlaceNameShortener.shorten($0.name, maxLength: DropComposeViewModel.maxPlaceNameLength),
                    address: $0.address
                )
            }
    }

    // MARK: 지도에 보여줄 값

    /// 이미 연 쪽지는 보관함에서만 본다.
    func mapNotes(from notes: [Note]) -> [Note] {
        notes.filter { !$0.isUnlocked }
    }

    /// 열람일이 이른 순. 이미 열 수 있는 캡슐이 앞에 온다.
    func pickerOrder(_ notes: [Note]) -> [Note] {
        mapNotes(from: notes).sorted { ($0.unlockDate, $0.createdAt) < ($1.unlockDate, $1.createdAt) }
    }

    /// 열람 가능일이 됐는지 (위치와 무관)
    func isReleased(_ note: Note) -> Bool {
        now() >= note.unlockDate
    }

    // MARK: 카드에 보여줄 값

    /// 열린 쪽지 화면과 같은 UnlockEvaluator로 판정한다.
    func state(for note: Note) -> NoteState {
        let basis = evaluationBasis
        return evaluator.evaluate(UnlockInput(
            isAlreadyUnlocked: note.isUnlocked,
            unlockDate: note.unlockDate,
            now: basis.now,
            target: Coordinate(latitude: note.latitude, longitude: note.longitude),
            sample: basis.sample,
            permission: location.permission
        ))
    }

    /// 아직 안 열었고 지금 열 수 있는 쪽지 중 가장 가까운 것
    func nearbyOpenableNote(in notes: [Note]) -> Note? {
        mapNotes(from: notes)
            .filter { state(for: $0).isAccessible }
            .min { (distanceMeters(to: $0) ?? .infinity) < (distanceMeters(to: $1) ?? .infinity) }
    }

    /// 마지막으로 잰 위치에서 쪽지까지의 거리. 아직 못 쟀으면 nil
    func distanceMeters(to note: Note) -> Double? {
        guard let sample = evaluationBasis.sample else { return nil }
        return GeoMath.distanceMeters(
            from: sample.coordinate,
            to: Coordinate(latitude: note.latitude, longitude: note.longitude)
        )
    }

    /// 캡슐을 아직 열 수 없을 때, 이유와 해결 방법을 알려 주는 안내. 열 수 있거나 알려 줄 게 없으면 nil
    func unlockHint(for note: Note) -> String? {
        switch state(for: note) {
        case .beforeReleaseDate:
            return "열람 가능한 날짜가 아직 안 됐어요"
        case .outOfRange:
            return "\(Int(GeofencePolicy.provisional.unlockRadiusMeters))m 이내로 가까이 가면 열 수 있어요"
        case .insufficientAccuracy:
            return "위치 신호가 약해요. 새로고침해 주세요"
        case .needsLocationCheck:
            return "위치를 새로고침해 주세요"
        case .permissionDenied, .unlocked:
            return nil
        }
    }

    /// 열람 가능일까지 남은 날짜 수 (D-day). 오늘이면 0, 지났으면 음수
    func daysUntilRelease(for note: Note) -> Int {
        let today = calendar.startOfDay(for: now())
        let releaseDay = calendar.startOfDay(for: note.unlockDate)
        return calendar.dateComponents([.day], from: today, to: releaseDay).day ?? 0
    }
}
