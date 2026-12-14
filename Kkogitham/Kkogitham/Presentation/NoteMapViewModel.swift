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

    @ObservationIgnored private let location: any LocationProviding
    @ObservationIgnored private let evaluator: UnlockEvaluator
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let permissionPromptTimeout: TimeInterval

    init(
        location: any LocationProviding,
        evaluator: UnlockEvaluator? = nil,
        calendar: Calendar = .current,
        now: @escaping () -> Date = { Date() },
        permissionPromptTimeout: TimeInterval = 30
    ) {
        self.location = location
        self.evaluator = evaluator ?? UnlockEvaluator()
        self.calendar = calendar
        self.now = now
        self.permissionPromptTimeout = permissionPromptTimeout
    }

    private var currentSample: LocationSample? {
        if case .measured(let sample) = locationStatus { return sample }
        return nil
    }

    // MARK: 위치

    func refreshLocation() async {
        guard locationStatus != .measuring else { return }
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

    // MARK: 카드에 보여줄 값

    /// 열린 쪽지 화면과 같은 UnlockEvaluator로 판정한다.
    func state(for note: Note) -> NoteState {
        evaluator.evaluate(UnlockInput(
            isAlreadyUnlocked: note.isUnlocked,
            unlockDate: note.unlockDate,
            now: now(),
            target: Coordinate(latitude: note.latitude, longitude: note.longitude),
            sample: currentSample,
            permission: location.permission
        ))
    }

    /// 마지막으로 잰 위치에서 쪽지까지의 거리. 아직 못 쟀으면 nil
    func distanceMeters(to note: Note) -> Double? {
        guard let sample = currentSample else { return nil }
        return GeoMath.distanceMeters(
            from: sample.coordinate,
            to: Coordinate(latitude: note.latitude, longitude: note.longitude)
        )
    }

    /// 열람 가능일까지 남은 날짜 수 (D-day). 오늘이거나 지났으면 0
    func daysUntilRelease(for note: Note) -> Int {
        let today = calendar.startOfDay(for: now())
        let releaseDay = calendar.startOfDay(for: note.unlockDate)
        return max(0, calendar.dateComponents([.day], from: today, to: releaseDay).day ?? 0)
    }
}
