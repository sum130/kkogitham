//
//  NearbyAlertSyncUseCase.swift
//  Kkogitham
//

import Foundation

/// 저장된 캡슐을 읽어 알림용 지오펜스 목록을 다시 만들어 등록한다.
/// 캡슐 저장·삭제·개봉, 앱 실행, 큰 이동 뒤에 호출한다.
@MainActor
final class NearbyAlertSyncUseCase {
    private let repository: any NoteRepository
    private let location: any LocationProviding
    private let registrar: any GeofenceRegistering
    private let planner: NearbyAlertPlanner
    private let now: () -> Date

    // 갱신 요청이 겹치면 하나씩만 돌리고, 도는 중에 온 요청은 끝난 뒤 한 번만 더 처리한다
    private var isRunning = false
    private var needsRerun = false

    init(
        repository: any NoteRepository,
        location: any LocationProviding,
        registrar: any GeofenceRegistering,
        planner: NearbyAlertPlanner = NearbyAlertPlanner(),
        now: @escaping () -> Date = { Date() }
    ) {
        self.repository = repository
        self.location = location
        self.registrar = registrar
        self.planner = planner
        self.now = now
    }

    func refresh() async {
        if isRunning {
            needsRerun = true
            return
        }
        isRunning = true
        defer { isRunning = false }
        repeat {
            needsRerun = false
            await performRefresh()
        } while needsRerun
    }

    private func performRefresh() async {
        guard let notes = try? repository.fetchAllNotes() else { return }

        // 기준 위치는 우선순위(가까운 곳)에만 쓰인다. 없으면 새로 한 번 받아 보고, 그래도 없으면 미룬다.
        var origin = location.lastSample?.coordinate
        if origin == nil {
            origin = await location.requestFreshSample()?.coordinate
        }
        guard let origin else { return }

        let targets = planner.targets(
            for: notes.map(AlertCandidate.init(note:)),
            origin: origin,
            now: now()
        )
        registrar.registerCapsuleRegions(targets)
    }
}
