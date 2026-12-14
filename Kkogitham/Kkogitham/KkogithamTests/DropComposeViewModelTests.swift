//
//  DropComposeViewModelTests.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/11/26.
//

import XCTest
@testable import Kkogitham

@MainActor
private final class DropFakeLocation: LocationProviding {
    var permission: LocationPermission
    var lastSample: LocationSample?
    private let freshSamples: [LocationSample?]
    private(set) var freshRequestCount = 0

    init(permission: LocationPermission = .granted, freshSamples: [LocationSample?] = []) {
        self.permission = permission
        self.freshSamples = freshSamples
    }

    func requestWhenInUse() {}

    func requestFreshSample() async -> LocationSample? {
        let index = freshRequestCount
        freshRequestCount += 1
        guard !freshSamples.isEmpty else { return nil }
        return freshSamples[min(index, freshSamples.count - 1)]
    }
}

private struct SaveFailure: Error {}

@MainActor
private final class DropFakeRepository: NoteRepository {
    private(set) var saved: [Note] = []
    var failSave = false

    func fetchAllNotes() throws -> [Note] { saved }
    func fetchNote(by id: UUID) throws -> Note? { nil }
    func save(_ note: Note) throws {
        if failSave { throw SaveFailure() }
        saved.append(note)
    }
    func markAsUnlocked(id: UUID, at date: Date) throws {}
    func delete(_ note: Note) throws {}
}

@MainActor
final class DropComposeViewModelTests: XCTestCase {
    private func sample(accuracy: Double = 10, age: TimeInterval = 0, lat: Double = 37.5) -> LocationSample {
        LocationSample(
            latitude: lat,
            longitude: 127.0,
            horizontalAccuracy: accuracy,
            timestamp: Date().addingTimeInterval(-age)
        )
    }

    private static func makeDefaults() -> UserDefaults {
        UserDefaults(suiteName: "DropComposeViewModelTests-\(UUID().uuidString)")!
    }

    private func makeVM(
        location: DropFakeLocation,
        repository: DropFakeRepository? = nil,
        defaults: UserDefaults? = nil,
        validator: NoteDraftValidator = NoteDraftValidator(),
        processPhoto: @escaping (Data) async -> Data? = { $0 }
    ) -> DropComposeViewModel {
        DropComposeViewModel(
            repository: repository ?? DropFakeRepository(),
            location: location,
            validator: validator,
            permissionPromptTimeout: 0,
            defaults: defaults ?? Self.makeDefaults(),
            processPhoto: processPhoto
        )
    }

    func test_measure_success() async {
        let location = DropFakeLocation(freshSamples: [sample()])
        let vm = makeVM(location: location)
        await vm.measureLocation()
        guard case .measured = vm.locationStatus else { return XCTFail("got \(vm.locationStatus)") }
        XCTAssertTrue(vm.isLocationReady)
        XCTAssertEqual(location.freshRequestCount, 1)
    }

    func test_measure_permissionDenied_doesNotRequestLocation() async {
        let location = DropFakeLocation(permission: .denied, freshSamples: [sample()])
        let vm = makeVM(location: location)
        await vm.measureLocation()
        XCTAssertEqual(vm.locationStatus, .permissionDenied)
        XCTAssertEqual(location.freshRequestCount, 0)
    }

    func test_measure_noSample_failed() async {
        let vm = makeVM(location: DropFakeLocation(freshSamples: []))
        await vm.measureLocation()
        XCTAssertEqual(vm.locationStatus, .failed)
    }

    func test_canSave_requiresContentAndLocation() async {
        let vm = makeVM(location: DropFakeLocation(freshSamples: [sample()]))
        XCTAssertFalse(vm.canSave)
        await vm.measureLocation()
        XCTAssertFalse(vm.canSave)          // 본문 없음
        vm.content = "안녕"
        XCTAssertTrue(vm.canSave)
    }

    func test_canSave_blockedByPoorAccuracy() async {
        let vm = makeVM(location: DropFakeLocation(freshSamples: [sample(accuracy: 80)]))
        await vm.measureLocation()
        vm.content = "안녕"
        XCTAssertFalse(vm.isLocationReady)
        XCTAssertFalse(vm.canSave)
    }

    func test_dateBeforeTomorrow_blocksSave() async {
        let vm = makeVM(location: DropFakeLocation(freshSamples: [sample()]))
        await vm.measureLocation()
        vm.content = "안녕"
        vm.unlockDate = Date()
        XCTAssertTrue(vm.issues.contains(.unlockDateTooEarly))
        XCTAssertFalse(vm.canSave)
    }

    func test_hasInput() async {
        let vm = makeVM(location: DropFakeLocation(), processPhoto: { _ in Data([1]) })
        XCTAssertFalse(vm.hasInput)
        vm.content = "  \n "
        XCTAssertFalse(vm.hasInput)          // 공백만 있으면 입력으로 보지 않음
        vm.content = "안녕"
        XCTAssertTrue(vm.hasInput)
        vm.content = ""
        await vm.setPhoto(Data([1]))
        XCTAssertTrue(vm.hasInput)           // 사진만 있어도 입력으로 봄
    }

    func test_save_savesTrimmedNoteWithSampleAndNormalizedDate() async throws {
        let repo = DropFakeRepository()
        let vm = makeVM(
            location: DropFakeLocation(freshSamples: [sample(lat: 37.1234)]),
            repository: repo,
            processPhoto: { _ in Data([9, 9]) }
        )
        await vm.measureLocation()
        await vm.setPhoto(Data([1]))
        vm.placeName = "  홍대입구  "
        vm.content = "  안녕  \n"

        let ok = await vm.save()

        XCTAssertTrue(ok)
        XCTAssertEqual(repo.saved.count, 1)
        let note = try XCTUnwrap(repo.saved.first)
        XCTAssertEqual(note.placeName, "홍대입구")
        XCTAssertEqual(note.content, "안녕")
        XCTAssertEqual(note.latitude, 37.1234, accuracy: 0.0001)
        XCTAssertEqual(note.photoData, Data([9, 9]))
        XCTAssertEqual(note.unlockDate, Calendar.current.startOfDay(for: note.unlockDate))
    }

    func test_save_poorAccuracy_isBlocked() async {
        let repo = DropFakeRepository()
        let vm = makeVM(location: DropFakeLocation(freshSamples: [sample(accuracy: 80)]), repository: repo)
        await vm.measureLocation()
        vm.content = "안녕"
        let ok = await vm.save()
        XCTAssertFalse(ok)
        XCTAssertTrue(repo.saved.isEmpty)
    }

    func test_save_staleSample_remeasuresFirst() async {
        let repo = DropFakeRepository()
        let location = DropFakeLocation(freshSamples: [
            sample(age: 120, lat: 37.1),   // 화면 진입 때 측정, 저장 시점에는 오래됨
            sample(age: 0, lat: 37.9)      // 저장 직전 재측정
        ])
        let vm = makeVM(location: location, repository: repo)
        await vm.measureLocation()
        vm.content = "안녕"

        let ok = await vm.save()

        XCTAssertTrue(ok)
        XCTAssertEqual(location.freshRequestCount, 2)
        XCTAssertEqual(repo.saved.first?.latitude ?? 0, 37.9, accuracy: 0.0001)
    }

    func test_save_sampleOlderThanPolicyLimit_remeasures() async {
        var validator = NoteDraftValidator()
        validator.policy.maxSampleAgeForSaveSeconds = 10
        let location = DropFakeLocation(freshSamples: [sample(age: 20), sample()])
        let vm = makeVM(location: location, validator: validator)
        await vm.measureLocation()
        vm.content = "안녕"
        _ = await vm.save()
        XCTAssertEqual(location.freshRequestCount, 2)
    }

    func test_save_freshSample_doesNotRemeasure() async {
        let location = DropFakeLocation(freshSamples: [sample()])
        let vm = makeVM(location: location)
        await vm.measureLocation()
        vm.content = "안녕"
        _ = await vm.save()
        XCTAssertEqual(location.freshRequestCount, 1)
    }

    func test_save_repositoryFailure_setsError() async {
        let repo = DropFakeRepository()
        repo.failSave = true
        let vm = makeVM(location: DropFakeLocation(freshSamples: [sample()]), repository: repo)
        await vm.measureLocation()
        vm.content = "안녕"
        let ok = await vm.save()
        XCTAssertFalse(ok)
        XCTAssertNotNil(vm.saveError)
    }

    func test_setPhoto_failure_setsErrorAndKeepsNoPhoto() async {
        let vm = makeVM(location: DropFakeLocation(), processPhoto: { _ in nil })
        await vm.setPhoto(Data([1]))
        XCTAssertNil(vm.photoData)
        XCTAssertNotNil(vm.photoError)
    }

    func test_removePhoto() async {
        let vm = makeVM(location: DropFakeLocation(), processPhoto: { _ in Data([7]) })
        await vm.setPhoto(Data([1]))
        XCTAssertNotNil(vm.photoData)
        vm.removePhoto()
        XCTAssertNil(vm.photoData)
    }
    func test_clampInputs_limitsLength() {
        let vm = makeVM(location: DropFakeLocation())
        vm.content = String(repeating: "가", count: 250)
        vm.placeName = String(repeating: "나", count: 50)
        vm.senderName = String(repeating: "다", count: 20)
        vm.clampInputs()
        XCTAssertEqual(vm.content.count, 200)
        XCTAssertEqual(vm.placeName.count, 30)
        XCTAssertEqual(vm.senderName.count, 12)
    }
    func test_senderName_loadsFromDefaults_savedOnNote_andRemembered() async throws {
        let defaults = Self.makeDefaults()
        defaults.set("수민", forKey: DropComposeViewModel.senderNameDefaultsKey)
        let repo = DropFakeRepository()
        let vm = makeVM(location: DropFakeLocation(freshSamples: [sample()]), repository: repo, defaults: defaults)
        XCTAssertEqual(vm.senderName, "수민")

        await vm.measureLocation()
        vm.content = "안녕"
        vm.senderName = "  민수  "
        let ok = await vm.save()

        XCTAssertTrue(ok)
        XCTAssertEqual(repo.saved.first?.senderName, "민수")
        XCTAssertEqual(defaults.string(forKey: DropComposeViewModel.senderNameDefaultsKey), "민수")
    }

    func test_placeLabel_fallsBackWhenEmpty() {
        let vm = makeVM(location: DropFakeLocation())
        vm.placeName = "   "
        XCTAssertEqual(vm.placeLabel, "이름 없는 장소")
        vm.placeName = " 홍대입구 "
        XCTAssertEqual(vm.placeLabel, "홍대입구")
    }
}
