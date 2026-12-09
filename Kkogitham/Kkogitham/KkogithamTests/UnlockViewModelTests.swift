//
//  UnlockViewModelTests.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/9/26.
//

import XCTest
@testable import Kkogitham

@MainActor
private final class FakeLocation: LocationProviding {
    var permission: LocationPermission
    var lastSample: LocationSample?
    var freshSample: LocationSample?
    private(set) var freshRequestCount = 0
    private(set) var whenInUseRequestCount = 0

    init(permission: LocationPermission = .granted, freshSample: LocationSample? = nil) {
        self.permission = permission
        self.freshSample = freshSample
    }

    func requestWhenInUse() { whenInUseRequestCount += 1 }

    func requestFreshSample() async -> LocationSample? {
        freshRequestCount += 1
        return freshSample
    }
}

@MainActor
private final class FakeRepository: NoteRepository {
    private(set) var unlockedIDs: [UUID] = []
    func fetchAllNotes() throws -> [Note] { [] }
    func fetchNote(by id: UUID) throws -> Note? { nil }
    func save(_ note: Note) throws {}
    func markAsUnlocked(id: UUID, at date: Date) throws { unlockedIDs.append(id) }
    func delete(_ note: Note) throws {}
}

@MainActor
final class UnlockViewModelTests: XCTestCase {
    private let lat = 37.5665
    private let lon = 126.9780

    private func makeNote(unlockedAlready: Bool = false, daysFromNow: Double = -1) -> Note {
        Note(
            placeName: "테스트",
            content: "내용",
            latitude: lat,
            longitude: lon,
            unlockDate: Date().addingTimeInterval(daysFromNow * 86_400),
            isUnlocked: unlockedAlready
        )
    }

    // 위도 1도 ≈ 111,195m
    private func sample(northMeters: Double = 0, accuracy: Double = 10) -> LocationSample {
        LocationSample(
            latitude: lat + northMeters / 111_195,
            longitude: lon,
            horizontalAccuracy: accuracy,
            timestamp: Date()
        )
    }

    private func makeViewModel(
        note: Note,
        location: FakeLocation,
        repository: FakeRepository
    ) -> UnlockViewModel {
        UnlockViewModel(note: note, repository: repository, location: location, permissionPromptTimeout: 0)
    }

    func test_beforeReleaseDate_doesNotRequestLocation() async {
        let location = FakeLocation(freshSample: sample())
        let vm = makeViewModel(note: makeNote(daysFromNow: 3), location: location, repository: FakeRepository())
        await vm.check()
        guard case .result(.beforeReleaseDate) = vm.status else { return XCTFail("got \(vm.status)") }
        XCTAssertEqual(location.freshRequestCount, 0)
        XCTAssertEqual(location.whenInUseRequestCount, 0)
    }

    func test_alreadyUnlocked_doesNotRequestLocation() async {
        let location = FakeLocation()
        let vm = makeViewModel(note: makeNote(unlockedAlready: true), location: location, repository: FakeRepository())
        await vm.check()
        XCTAssertEqual(vm.status, .result(.unlocked))
        XCTAssertEqual(location.freshRequestCount, 0)
    }

    func test_nearTarget_unlocksAndSaves() async {
        let note = makeNote()
        let repo = FakeRepository()
        let vm = makeViewModel(note: note, location: FakeLocation(freshSample: sample(northMeters: 10)), repository: repo)
        await vm.check()
        XCTAssertEqual(vm.status, .result(.unlocked))
        XCTAssertTrue(vm.isOpen)
        XCTAssertEqual(repo.unlockedIDs, [note.id])
    }

    func test_farFromTarget_outOfRange_doesNotSave() async {
        let repo = FakeRepository()
        let vm = makeViewModel(note: makeNote(), location: FakeLocation(freshSample: sample(northMeters: 300)), repository: repo)
        await vm.check()
        guard case .result(.outOfRange) = vm.status else { return XCTFail("got \(vm.status)") }
        XCTAssertFalse(vm.isOpen)
        XCTAssertTrue(repo.unlockedIDs.isEmpty)
    }

    func test_poorAccuracy_nearTarget_insufficientAccuracy() async {
        let vm = makeViewModel(note: makeNote(),
                               location: FakeLocation(freshSample: sample(northMeters: 10, accuracy: 80)),
                               repository: FakeRepository())
        await vm.check()
        XCTAssertEqual(vm.status, .result(.insufficientAccuracy(currentAccuracy: 80)))
    }

    func test_noSample_needsLocationCheck() async {
        let vm = makeViewModel(note: makeNote(), location: FakeLocation(freshSample: nil), repository: FakeRepository())
        await vm.check()
        XCTAssertEqual(vm.status, .result(.needsLocationCheck))
    }

    func test_permissionDenied_doesNotRequestLocation() async {
        let location = FakeLocation(permission: .denied, freshSample: sample())
        let vm = makeViewModel(note: makeNote(), location: location, repository: FakeRepository())
        await vm.check()
        XCTAssertEqual(vm.status, .result(.permissionDenied))
        XCTAssertEqual(location.freshRequestCount, 0)
        XCTAssertEqual(location.whenInUseRequestCount, 0)
    }

    func test_permissionNotDetermined_requestsOnce_thenPermissionDenied() async {
        let location = FakeLocation(permission: .notDetermined, freshSample: sample())
        let vm = makeViewModel(note: makeNote(), location: location, repository: FakeRepository())
        await vm.check()
        XCTAssertEqual(location.whenInUseRequestCount, 1)
        XCTAssertEqual(vm.status, .result(.permissionDenied))
    }
}
