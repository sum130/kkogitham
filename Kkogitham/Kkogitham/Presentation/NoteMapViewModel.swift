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
        evaluator.evaluate(UnlockInput(
            isAlreadyUnlocked: note.isUnlocked,
            unlockDate: note.unlockDate,
            now: now(),
            target: Coordinate(latitude: note.latitude, longitude: note.longitude),
            sample: currentSample,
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
        guard let sample = currentSample else { return nil }
        return GeoMath.distanceMeters(
            from: sample.coordinate,
            to: Coordinate(latitude: note.latitude, longitude: note.longitude)
        )
    }

    /// 열람 가능일까지 남은 날짜 수 (D-day). 오늘이면 0, 지났으면 음수
    func daysUntilRelease(for note: Note) -> Int {
        let today = calendar.startOfDay(for: now())
        let releaseDay = calendar.startOfDay(for: note.unlockDate)
        return calendar.dateComponents([.day], from: today, to: releaseDay).day ?? 0
    }
}
