//
//  DropComposeViewModel.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/11/26.
//

import Foundation
import Observation

@MainActor
@Observable
final class DropComposeViewModel {
    enum LocationStatus: Equatable {
        case measuring
        case measured(LocationSample)
        case permissionDenied
        case failed
    }

    static let maxPlaceNameLength = 30
    static let maxSenderNameLength = 12
    static let senderNameDefaultsKey = "kkogitham.senderName"

    // 입력값
    var placeName = ""
    var content = ""
    var senderName: String
    var unlockDate: Date
    /// DEBUG 화면에서만 노출되는 스위치
    var allowsSameDayUnlock = false

    // 상태
    private(set) var photoData: Data?
    private(set) var photoError: String?
    private(set) var isProcessingPhoto = false
    private(set) var locationStatus: LocationStatus = .measuring
    private(set) var isSaving = false
    private(set) var saveError: String?

    @ObservationIgnored private var isMeasuring = false
    @ObservationIgnored private let repository: any NoteRepository
    @ObservationIgnored private let location: any LocationProviding
    @ObservationIgnored private let baseValidator: NoteDraftValidator
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let permissionPromptTimeout: TimeInterval
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let processPhoto: (Data) async -> Data?

    init(
        repository: any NoteRepository,
        location: any LocationProviding,
        initialPlaceName: String = "",
        validator: NoteDraftValidator = NoteDraftValidator(),
        now: @escaping () -> Date = { Date() },
        permissionPromptTimeout: TimeInterval = 30,
        defaults: UserDefaults = .standard,
        processPhoto: @escaping (Data) async -> Data? = PhotoProcessor.process
    ) {
        self.repository = repository
        self.location = location
        self.placeName = String(initialPlaceName.prefix(Self.maxPlaceNameLength))
        self.baseValidator = validator
        self.now = now
        self.permissionPromptTimeout = permissionPromptTimeout
        self.defaults = defaults
        self.processPhoto = processPhoto
        self.unlockDate = validator.earliestUnlockDate(now: now())
        self.senderName = defaults.string(forKey: Self.senderNameDefaultsKey) ?? ""
    }

    // MARK: 파생 값
    private var activeValidator: NoteDraftValidator {
        var validator = baseValidator
        validator.allowsSameDayUnlock = allowsSameDayUnlock
        return validator
    }

    var earliestUnlockDate: Date { activeValidator.earliestUnlockDate(now: now()) }

    var placeLabel: String {
        let trimmed = placeName.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "이름 없는 장소" : trimmed
    }

    private var currentSample: LocationSample? {
        if case .measured(let sample) = locationStatus { return sample }
        return nil
    }

    var isLocationReady: Bool {
        guard let sample = currentSample else { return false }
        return sample.horizontalAccuracy >= 0
            && sample.horizontalAccuracy <= baseValidator.policy.maxAccuracyMeters
    }

    var issues: [NoteDraftIssue] {
        activeValidator.validate(
            NoteDraft(placeName: placeName, content: content, unlockDate: unlockDate, location: currentSample),
            now: now()
        )
    }

    var canSave: Bool {
        issues.isEmpty && !isSaving && !isProcessingPhoto
    }

    /// 취소할 때 "버릴까요?"를 물을지 판단하는 용도 (자동으로 채워지는 보내는 사람 이름은 제외)
    var hasInput: Bool {
        !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || !placeName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            || photoData != nil
    }

    private var hasRecentSample: Bool {
        guard let sample = currentSample else { return false }
        return now().timeIntervalSince(sample.timestamp) <= baseValidator.policy.maxSampleAgeForSaveSeconds
    }

    // MARK: 입력 보조
    func clampInputs() {
        if content.count > NoteDraftValidator.maxContentLength {
            content = String(content.prefix(NoteDraftValidator.maxContentLength))
        }
        if placeName.count > Self.maxPlaceNameLength {
            placeName = String(placeName.prefix(Self.maxPlaceNameLength))
        }
        if senderName.count > Self.maxSenderNameLength {
            senderName = String(senderName.prefix(Self.maxSenderNameLength))
        }
    }

    // MARK: 위치
    func measureLocation() async {
        guard !isMeasuring else { return }
        isMeasuring = true
        defer { isMeasuring = false }

        locationStatus = .measuring
        guard await location.ensureWhenInUsePermission(timeout: permissionPromptTimeout) else {
            locationStatus = .permissionDenied
            return
        }
        if let sample = await location.requestFreshSample() {
            locationStatus = .measured(sample)
        } else {
            locationStatus = .failed
        }
    }

    // MARK: 사진
    func setPhoto(_ data: Data?) async {
        photoError = nil
        guard let data else {
            photoError = "사진을 불러오지 못했어요. 다른 사진을 선택해주세요."
            return
        }
        isProcessingPhoto = true
        defer { isProcessingPhoto = false }
        if let processed = await processPhoto(data) {
            photoData = processed
        } else {
            photoError = "사진을 불러오지 못했어요. 다른 사진을 선택해주세요."
        }
    }

    func removePhoto() {
        photoData = nil
        photoError = nil
    }

    // MARK: 저장
    func save() async -> Bool {
        guard !isSaving else { return false }
        isSaving = true
        saveError = nil
        defer { isSaving = false }

        // 위치가 오래됐으면 다시 측정
        if !hasRecentSample { await measureLocation() }

        guard issues.isEmpty, let sample = currentSample else {
            saveError = "위치 신호를 다시 확인해주세요."
            return false
        }

        let sender = senderName.trimmingCharacters(in: .whitespacesAndNewlines)
        let note = Note(
            placeName: placeName.trimmingCharacters(in: .whitespacesAndNewlines),
            content: content.trimmingCharacters(in: .whitespacesAndNewlines),
            latitude: sample.latitude,
            longitude: sample.longitude,
            unlockDate: activeValidator.normalizedUnlockDate(unlockDate),
            photoData: photoData,
            senderName: sender
        )
        do {
            try repository.save(note)
            defaults.set(sender, forKey: Self.senderNameDefaultsKey)
            return true
        } catch {
            saveError = "저장하지 못했어요. 잠시 후 다시 시도해주세요."
            return false
        }
    }
}
