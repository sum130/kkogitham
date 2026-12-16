//
//  NearbyAlertPlannerTests.swift
//  Kkogitham
//

import XCTest
@testable import Kkogitham

@MainActor
final class NearbyAlertPlannerTests: XCTestCase {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Seoul")!
        return calendar
    }

    private let origin = Coordinate(latitude: 37.5, longitude: 127.0)

    private func date(_ day: Int, _ hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
    }

    /// 위도 0.0001도는 약 11m
    private func candidate(
        latitude: Double = 37.5,
        unlockDay: Int = 1,
        isUnlocked: Bool = false
    ) -> AlertCandidate {
        AlertCandidate(
            id: UUID(),
            coordinate: Coordinate(latitude: latitude, longitude: 127.0),
            unlockDate: date(unlockDay, 0),
            isUnlocked: isUnlocked
        )
    }

    private func planner(maxRegions: Int = 18) -> NearbyAlertPlanner {
        var planner = NearbyAlertPlanner(calendar: calendar)
        planner.policy.maxRegions = maxRegions
        return planner
    }

    // MARK: 등록 대상

    func test_targets_samePlace_registersOnce() {
        let first = candidate(unlockDay: 1)
        let second = candidate(latitude: 37.5001, unlockDay: 2)

        let targets = planner().targets(for: [second, first], origin: origin, now: date(10))

        XCTAssertEqual(targets.map(\.id), [first.id.uuidString])
        XCTAssertEqual(targets.first?.radiusMeters, 150)
    }

    func test_targets_skipsOpenedCapsules() {
        let targets = planner().targets(for: [candidate(isUnlocked: true)], origin: origin, now: date(10))

        XCTAssertTrue(targets.isEmpty)
    }

    func test_targets_releasedFirstEvenIfFarther() {
        let sealedNear = candidate(latitude: 37.501, unlockDay: 20)
        let releasedFar = candidate(latitude: 37.51, unlockDay: 1)

        let targets = planner(maxRegions: 1).targets(for: [sealedNear, releasedFar], origin: origin, now: date(10))

        XCTAssertEqual(targets.map(\.id), [releasedFar.id.uuidString])
    }

    func test_targets_fillsRemainingSlotsWithSealed() {
        let sealed = candidate(latitude: 37.501, unlockDay: 20)
        let released = candidate(latitude: 37.51, unlockDay: 1)

        let targets = planner().targets(for: [sealed, released], origin: origin, now: date(10))

        XCTAssertEqual(targets.map(\.id), [released.id.uuidString, sealed.id.uuidString])
    }

    // MARK: 알림 판단

    private func notify(
        _ candidates: [AlertCandidate],
        last: [UUID: Date] = [:],
        now: Date
    ) -> [UUID] {
        planner().noteIDsToNotify(at: origin, candidates: candidates, lastNotifiedAt: last, now: now)
    }

    func test_notify_beforeReleaseDate_isEmpty() {
        XCTAssertTrue(notify([candidate(unlockDay: 20)], now: date(10)).isEmpty)
    }

    func test_notify_releasedNearPlace_returnsOnlyOpenable() {
        let openable = candidate()
        let others = [candidate(unlockDay: 20), candidate(isUnlocked: true), candidate(latitude: 37.51)]

        XCTAssertEqual(notify([openable] + others, now: date(10)), [openable.id])
    }

    func test_notify_sameDay_isNotRepeated() {
        let capsule = candidate()

        XCTAssertTrue(notify([capsule], last: [capsule.id: date(10, 9)], now: date(10, 23)).isEmpty)
    }

    func test_notify_nextDay_isRepeated() {
        let capsule = candidate()

        XCTAssertEqual(notify([capsule], last: [capsule.id: date(10, 18)], now: date(11, 9)), [capsule.id])
    }

    func test_notify_otherCapsuleAtPlaceNotifiedToday_isNotRepeated() {
        let notified = candidate()
        let newlyReleased = candidate(unlockDay: 10)

        XCTAssertTrue(notify([notified, newlyReleased], last: [notified.id: date(10, 9)], now: date(10, 12)).isEmpty)
    }
}

@MainActor
private final class AlertFakeRepository: NoteRepository {
    var notes: [Note] = []

    func fetchAllNotes() throws -> [Note] { notes }
    func fetchNote(by id: UUID) throws -> Note? { nil }
    func save(_ note: Note) throws {}
    func markAsUnlocked(id: UUID, at date: Date) throws {}
    func delete(_ note: Note) throws {}
}

@MainActor
private final class AlertFakeNotifier: NearbyAlertNotifying {
    private(set) var count = 0
    func notifyNearbyCapsule() { count += 1 }
}

@MainActor
final class NearbyAlertUseCaseTests: XCTestCase {
    private let center = Coordinate(latitude: 37.5, longitude: 127.0)
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func note(releasedSecondsAgo: TimeInterval) -> Note {
        Note(
            placeName: "테스트 장소",
            content: "안녕",
            latitude: 37.5,
            longitude: 127.0,
            unlockDate: now.addingTimeInterval(-releasedSecondsAgo)
        )
    }

    private func makeUseCase(notes: [Note], notifier: AlertFakeNotifier) -> NearbyAlertUseCase {
        let repository = AlertFakeRepository()
        repository.notes = notes
        return NearbyAlertUseCase(
            repository: repository,
            notifier: notifier,
            defaults: UserDefaults(suiteName: "NearbyAlertUseCaseTests-\(UUID().uuidString)")!,
            now: { [now] in now }
        )
    }

    func test_entryTwiceSameDay_notifiesOnce() {
        let notifier = AlertFakeNotifier()
        let useCase = makeUseCase(notes: [note(releasedSecondsAgo: 60)], notifier: notifier)

        useCase.handleEntry(at: center)
        useCase.handleEntry(at: center)

        XCTAssertEqual(notifier.count, 1)
    }

    func test_entryBeforeReleaseDate_doesNotNotify() {
        let notifier = AlertFakeNotifier()
        let useCase = makeUseCase(notes: [note(releasedSecondsAgo: -86_400)], notifier: notifier)

        useCase.handleEntry(at: center)

        XCTAssertEqual(notifier.count, 0)
    }
}

@MainActor
private final class SyncFakeLocation: LocationProviding {
    var permission: LocationPermission = .granted
    var lastSample: LocationSample?
    var freshSample: LocationSample?
    private(set) var freshRequestCount = 0

    func requestWhenInUse() {}
    func requestFreshSample() async -> LocationSample? {
        freshRequestCount += 1
        await Task.yield()   // 실제처럼 잠깐 기다리는 동안 다른 요청이 끼어들 수 있게 한다
        lastSample = freshSample
        return freshSample
    }
}

@MainActor
private final class SyncFakeRegistrar: GeofenceRegistering {
    private(set) var registered: [[GeofenceTarget]] = []
    func registerCapsuleRegions(_ targets: [GeofenceTarget]) { registered.append(targets) }
}

@MainActor
final class NearbyAlertSyncUseCaseTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let sample = LocationSample(latitude: 37.5, longitude: 127.0, horizontalAccuracy: 10, timestamp: Date())

    private func note(isUnlocked: Bool = false) -> Note {
        let note = Note(
            placeName: "테스트 장소",
            content: "안녕",
            latitude: 37.5,
            longitude: 127.0,
            unlockDate: now.addingTimeInterval(-60)
        )
        note.isUnlocked = isUnlocked
        return note
    }

    private func makeUseCase(
        notes: [Note],
        location: SyncFakeLocation,
        registrar: SyncFakeRegistrar
    ) -> NearbyAlertSyncUseCase {
        let repository = AlertFakeRepository()
        repository.notes = notes
        return NearbyAlertSyncUseCase(
            repository: repository,
            location: location,
            registrar: registrar,
            now: { [now] in now }
        )
    }

    func test_refresh_registersUnopenedCapsules() async {
        let location = SyncFakeLocation()
        location.lastSample = sample
        let registrar = SyncFakeRegistrar()
        let target = note()

        await makeUseCase(notes: [target, note(isUnlocked: true)], location: location, registrar: registrar).refresh()

        XCTAssertEqual(registrar.registered.last?.map(\.id), [target.id.uuidString])
    }

    func test_refresh_noCapsules_clearsRegions() async {
        let location = SyncFakeLocation()
        location.lastSample = sample
        let registrar = SyncFakeRegistrar()

        await makeUseCase(notes: [], location: location, registrar: registrar).refresh()

        XCTAssertEqual(registrar.registered.count, 1)
        XCTAssertEqual(registrar.registered.last?.isEmpty, true)
    }

    func test_refresh_noLocation_asksOnceThenSkips() async {
        let location = SyncFakeLocation()
        let registrar = SyncFakeRegistrar()

        await makeUseCase(notes: [note()], location: location, registrar: registrar).refresh()

        XCTAssertEqual(location.freshRequestCount, 1)
        XCTAssertTrue(registrar.registered.isEmpty)
    }

    func test_refresh_noLastSampleButFreshArrives_registers() async {
        let location = SyncFakeLocation()
        location.freshSample = sample
        let registrar = SyncFakeRegistrar()

        await makeUseCase(notes: [note()], location: location, registrar: registrar).refresh()

        XCTAssertEqual(registrar.registered.last?.count, 1)
    }

    func test_refresh_overlappingCalls_asksLocationOnce() async {
        let location = SyncFakeLocation()
        location.freshSample = sample
        let registrar = SyncFakeRegistrar()
        let useCase = makeUseCase(notes: [note()], location: location, registrar: registrar)

        async let first: Void = useCase.refresh()
        async let second: Void = useCase.refresh()
        _ = await (first, second)

        XCTAssertEqual(location.freshRequestCount, 1)
        XCTAssertEqual(registrar.registered.last?.count, 1)
    }

    func test_refresh_afterFinished_runsAgain() async {
        let location = SyncFakeLocation()
        location.lastSample = sample
        let registrar = SyncFakeRegistrar()
        let useCase = makeUseCase(notes: [note()], location: location, registrar: registrar)

        await useCase.refresh()
        await useCase.refresh()

        XCTAssertEqual(registrar.registered.count, 2)
    }
}

@MainActor
private final class FakePermissions: NearbyAlertPermissionProviding {
    var isAlwaysLocationGranted = false
    var canRequestAlwaysLocation = true
    var notification: NotificationPermission = .notDetermined
    var notificationAnswer = true
    private(set) var notificationRequests = 0
    private(set) var alwaysRequests = 0

    func notificationPermission() async -> NotificationPermission { notification }
    func requestNotification() async -> Bool {
        notificationRequests += 1
        notification = notificationAnswer ? .granted : .denied
        return notificationAnswer
    }
    func requestAlwaysLocation() { alwaysRequests += 1 }
}

@MainActor
final class NearbyAlertPermissionViewModelTests: XCTestCase {
    private func makeViewModel(_ permissions: FakePermissions) -> NearbyAlertPermissionViewModel {
        NearbyAlertPermissionViewModel(
            permissions: permissions,
            defaults: UserDefaults(suiteName: "PermissionVMTests-\(UUID().uuidString)")!
        )
    }

    func test_shouldPresent_firstTimeWithPermissionsOff_isTrue() async {
        let viewModel = makeViewModel(FakePermissions())

        let result = await viewModel.shouldPresent()

        XCTAssertTrue(result)
    }

    func test_shouldPresent_allPermissionsOn_isFalse() async {
        let permissions = FakePermissions()
        permissions.isAlwaysLocationGranted = true
        permissions.notification = .granted

        let result = await makeViewModel(permissions).shouldPresent()

        XCTAssertFalse(result)
    }

    func test_shouldPresent_afterSkip_isFalse() async {
        let viewModel = makeViewModel(FakePermissions())

        viewModel.skip()
        let result = await viewModel.shouldPresent()

        XCTAssertFalse(result)
    }

    func test_accept_requestsBothPermissionsOnce() async {
        let permissions = FakePermissions()
        let viewModel = makeViewModel(permissions)

        await viewModel.accept()
        let again = await viewModel.shouldPresent()

        XCTAssertEqual(permissions.notificationRequests, 1)
        XCTAssertEqual(permissions.alwaysRequests, 1)
        XCTAssertFalse(again)
        XCTAssertEqual(viewModel.phase, .result)
    }

    func test_accept_notificationAlreadyDenied_doesNotAskAgainAndNeedsSettings() async {
        let permissions = FakePermissions()
        permissions.notification = .denied
        let viewModel = makeViewModel(permissions)

        await viewModel.accept()

        XCTAssertEqual(permissions.notificationRequests, 0)
        XCTAssertTrue(viewModel.needsSettings)
        XCTAssertFalse(viewModel.isNotificationOn)
    }

    func test_accept_locationAlreadyAlways_doesNotAskAgain() async {
        let permissions = FakePermissions()
        permissions.isAlwaysLocationGranted = true
        let viewModel = makeViewModel(permissions)

        await viewModel.accept()

        XCTAssertEqual(permissions.alwaysRequests, 0)
        XCTAssertTrue(viewModel.isLocationOn)
    }

    func test_accept_bothGranted_doesNotNeedSettings() async {
        let permissions = FakePermissions()
        permissions.canRequestAlwaysLocation = false
        permissions.isAlwaysLocationGranted = true
        let viewModel = makeViewModel(permissions)

        await viewModel.accept()

        XCTAssertFalse(viewModel.needsSettings)
    }
}

