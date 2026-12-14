//
//  NoteMapViewModelTests.swift
//  Kkogitham
//

import XCTest
@testable import Kkogitham

@MainActor
private final class MapFakeLocation: LocationProviding {
    var permission: LocationPermission
    var lastSample: LocationSample?
    private let freshSample: LocationSample?
    private(set) var freshRequestCount = 0

    init(permission: LocationPermission = .granted, freshSample: LocationSample? = nil) {
        self.permission = permission
        self.freshSample = freshSample
    }

    func requestWhenInUse() {}

    func requestFreshSample() async -> LocationSample? {
        freshRequestCount += 1
        return freshSample
    }
}

@MainActor
final class NoteMapViewModelTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul")!
        return calendar
    }

    private func sample(latitude: Double = 37.5, age: TimeInterval = 0) -> LocationSample {
        LocationSample(
            latitude: latitude,
            longitude: 127.0,
            horizontalAccuracy: 10,
            timestamp: now.addingTimeInterval(-age)
        )
    }

    private func note(daysFromNow: Int = -1, isUnlocked: Bool = false, latitude: Double = 37.5) -> Note {
        let today = calendar.startOfDay(for: now)
        return Note(
            placeName: "테스트 장소",
            content: "안녕",
            latitude: latitude,
            longitude: 127.0,
            unlockDate: calendar.date(byAdding: .day, value: daysFromNow, to: today)!,
            isUnlocked: isUnlocked
        )
    }

    private func makeVM(_ location: MapFakeLocation) -> NoteMapViewModel {
        NoteMapViewModel(
            location: location,
            calendar: calendar,
            now: { [now] in now },
            permissionPromptTimeout: 0
        )
    }

    func test_beforeRefresh_needsLocationCheck() {
        let vm = makeVM(MapFakeLocation())

        XCTAssertEqual(vm.state(for: note()), .needsLocationCheck)
        XCTAssertNil(vm.distanceMeters(to: note()))
    }

    func test_nearAfterReleaseDate_isAccessible() async {
        let vm = makeVM(MapFakeLocation(freshSample: sample()))

        await vm.refreshLocation()

        XCTAssertEqual(vm.state(for: note()), .unlocked)
    }

    func test_farFromNote_outOfRangeWithDistance() async {
        let vm = makeVM(MapFakeLocation(freshSample: sample(latitude: 37.51)))

        await vm.refreshLocation()

        guard case .outOfRange = vm.state(for: note()) else {
            return XCTFail("반경 밖이어야 함")
        }
        XCTAssertEqual(vm.distanceMeters(to: note()) ?? 0, 1112, accuracy: 5)
    }

    func test_beforeReleaseDate_isSealedEvenWhenNear() async {
        let vm = makeVM(MapFakeLocation(freshSample: sample()))

        await vm.refreshLocation()

        XCTAssertEqual(vm.state(for: note(daysFromNow: 30)).phase, .sealed)
        XCTAssertEqual(vm.daysUntilRelease(for: note(daysFromNow: 30)), 30)
    }

    func test_releaseDatePassed_daysUntilReleaseIsNegative() {
        let vm = makeVM(MapFakeLocation())

        XCTAssertEqual(vm.daysUntilRelease(for: note(daysFromNow: -3)), -3)
        XCTAssertEqual(vm.daysUntilRelease(for: note(daysFromNow: 0)), 0)
    }

    func test_alreadyUnlockedAndFar_isAccessible() async {
        let vm = makeVM(MapFakeLocation(freshSample: sample(latitude: 37.51)))

        await vm.refreshLocation()

        XCTAssertEqual(vm.state(for: note(isUnlocked: true)), .unlocked)
    }

    func test_staleSample_needsLocationCheck() async {
        let vm = makeVM(MapFakeLocation(freshSample: sample(age: 120)))

        await vm.refreshLocation()

        XCTAssertEqual(vm.state(for: note()), .needsLocationCheck)
    }

    func test_permissionDenied_doesNotRequestLocation() async {
        let location = MapFakeLocation(permission: .denied, freshSample: sample())
        let vm = makeVM(location)

        await vm.refreshLocation()

        XCTAssertEqual(vm.locationStatus, .permissionDenied)
        XCTAssertEqual(location.freshRequestCount, 0)
        XCTAssertEqual(vm.state(for: note()), .permissionDenied)
    }

    func test_nearbyOpenableNote_picksNearest() async {
        let vm = makeVM(MapFakeLocation(freshSample: sample()))
        await vm.refreshLocation()
        let farther = note(latitude: 37.5003)
        let nearest = note(latitude: 37.5001)

        XCTAssertIdentical(vm.nearbyOpenableNote(in: [farther, nearest]), nearest)
    }

    func test_nearbyOpenableNote_skipsOpenedSealedAndFar() async {
        let vm = makeVM(MapFakeLocation(freshSample: sample()))
        await vm.refreshLocation()
        let notes = [note(isUnlocked: true), note(daysFromNow: 3), note(latitude: 37.51)]

        XCTAssertNil(vm.nearbyOpenableNote(in: notes))
    }

    func test_mapNotes_excludesOpened() {
        let vm = makeVM(MapFakeLocation())
        let sealed = note()

        let result = vm.mapNotes(from: [note(isUnlocked: true), sealed])

        XCTAssertEqual(result.map(\.id), [sealed.id])
    }

    func test_isReleased_dependsOnUnlockDate() {
        let vm = makeVM(MapFakeLocation())

        XCTAssertTrue(vm.isReleased(note(daysFromNow: 0)))
        XCTAssertFalse(vm.isReleased(note(daysFromNow: 1)))
    }

    func test_pickerOrder_releasedFirstAndSkipsOpened() {
        let vm = makeVM(MapFakeLocation())
        let later = note(daysFromNow: 30)
        let soon = note(daysFromNow: 2)
        let released = note(daysFromNow: -3)

        let result = vm.pickerOrder([later, note(isUnlocked: true), soon, released])

        XCTAssertEqual(result.map(\.id), [released.id, soon.id, later.id])
    }

    func test_noSample_failed() async {
        let vm = makeVM(MapFakeLocation(freshSample: nil))

        await vm.refreshLocation()

        XCTAssertEqual(vm.locationStatus, .failed)
    }
}

@MainActor
final class NoteClustererTests: XCTestCase {
    /// 위도 0.0001도는 약 11m
    private func point(latitude: Double) -> ClusterPoint {
        ClusterPoint(id: UUID(), coordinate: Coordinate(latitude: latitude, longitude: 127.0))
    }

    func test_noPoints_noClusters() {
        XCTAssertTrue(NoteClusterer.cluster([], radiusMeters: 50).isEmpty)
    }

    func test_nearPoints_groupedWithCenterAndSpread() {
        let points = [point(latitude: 37.5), point(latitude: 37.5002)]

        let clusters = NoteClusterer.cluster(points, radiusMeters: 50)

        XCTAssertEqual(clusters.map(\.ids), [points.map(\.id)])
        XCTAssertEqual(clusters[0].center.latitude, 37.5001, accuracy: 0.000001)
        XCTAssertEqual(clusters[0].spreadMeters, 22, accuracy: 1)
    }

    func test_farPoints_stayApart() {
        let points = [point(latitude: 37.5), point(latitude: 37.51)]

        XCTAssertEqual(NoteClusterer.cluster(points, radiusMeters: 50).count, 2)
    }

    func test_largerRadius_mergesFarPoints() {
        let points = [point(latitude: 37.5), point(latitude: 37.51)]

        XCTAssertEqual(NoteClusterer.cluster(points, radiusMeters: 2000).count, 1)
    }
}
