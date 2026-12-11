//
//  UnlockViewModel.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/9/26.
//

import Foundation
import Observation

@MainActor
@Observable
final class UnlockViewModel {
    enum Status: Equatable {
        case idle
        case checking
        case result(NoteState)
    }
    
    private(set) var status: Status = .idle
    
    let note: Note
    private let repository: any NoteRepository
    private let location: any LocationProviding
    private let evaluator: UnlockEvaluator
    private let now: () -> Date
    private let permissionPromptTimeout: TimeInterval
    
    var unlockRadiusMeters: Double { evaluator.policy.unlockRadiusMeters }
    var isChecking: Bool { status == .checking }
    /// DB저장 일시적 실패해도 쪽지 열린 것으로 보여줌
    var isOpen: Bool { note.isUnlocked || status == .result(.unlocked) }
    
    init(
        note: Note,
        repository: any NoteRepository,
        location: any LocationProviding,
        evaluator: UnlockEvaluator = UnlockEvaluator(),
        now: @escaping () -> Date = { Date() },
        permissionPromptTimeout: TimeInterval = 30
    ) {
        self.note = note
        self.repository = repository
        self.location = location
        self.evaluator = evaluator
        self.now = now
        self.permissionPromptTimeout = permissionPromptTimeout
    }
    
    func check() async {
        guard !isChecking else { return }
        status = .checking
        
        // 1) 위치 필요 없는 판정: 이미 개봉됨 / 날짜 전
        let pre = evaluate(sample: nil, permission: .granted)
        if pre != .needsLocationCheck {
            status = .result(pre)
            return
        }
        
        // 2) 권한: 미결정이면 요청하고 응답 기다리기
        if location.permission == .notDetermined {
            location.requestWhenInUse()
            let deadline = Date().addingTimeInterval(permissionPromptTimeout)
            while location.permission == .notDetermined && Date() < deadline {
                try? await Task.sleep(nanoseconds: 200_000_000)
            }
        }
        guard location.permission == .granted else {
            status = .result(.permissionDenied)
            return
        }
        
        // 3) 새 위치로 판정
        let sample = await location.requestFreshSample()
        let state = evaluate(sample: sample, permission: .granted)
        
        if state == .unlocked {
            try? repository.markAsUnlocked(id: note.id, at: now())
        }
        status = .result(state)
    }
    
    private func evaluate(sample: LocationSample?, permission: LocationPermission) -> NoteState {
        evaluator.evaluate(UnlockInput(
            isAlreadyUnlocked: note.isUnlocked,
            unlockDate: note.unlockDate,
            now: now(),
            target: Coordinate(latitude: note.latitude, longitude: note.longitude),
            sample: sample,
            permission: permission
        ))
    }
}
