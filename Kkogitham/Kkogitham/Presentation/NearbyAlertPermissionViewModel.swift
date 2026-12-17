//
//  NearbyAlertPermissionViewModel.swift
//  Kkogitham
//

import Foundation
import Observation

/// 첫 캡슐을 저장한 뒤 한 번만 보여 주는 "근처 알림 권한 안내"의 상태.
@MainActor
@Observable
final class NearbyAlertPermissionViewModel: Identifiable {
    enum Phase: Equatable {
        case intro
        case result
    }

    static let promptShownDefaultsKey = "kkogitham.nearbyAlertPromptShown"

    let id = UUID()
    private(set) var phase: Phase = .intro
    private(set) var isLocationOn = false
    private(set) var isNotificationOn = false

    @ObservationIgnored private let permissions: any NearbyAlertPermissionProviding
    @ObservationIgnored private let defaults: UserDefaults

    init(permissions: any NearbyAlertPermissionProviding, defaults: UserDefaults = .standard) {
        self.permissions = permissions
        self.defaults = defaults
    }

    /// 한 번도 안 보여 줬고, 켜야 할 권한이 남아 있을 때만 보여 준다.
    func shouldPresent() async -> Bool {
        guard !defaults.bool(forKey: Self.promptShownDefaultsKey) else { return false }
        await refresh()
        return !(isLocationOn && isNotificationOn)
    }

    /// [허용하고 계속]: 시스템 권한 창을 차례로 띄운다. 거부돼도 앱은 그대로 쓸 수 있다.
    func accept() async {
        defaults.set(true, forKey: Self.promptShownDefaultsKey)
        if await permissions.notificationPermission() == .notDetermined {
            _ = await permissions.requestNotification()
        }
        if !permissions.isAlwaysLocationGranted, permissions.canRequestAlwaysLocation {
            permissions.requestAlwaysLocation()
        }
        phase = .result
        await refresh()
    }

    /// [나중에]: 다시 묻지 않는다. 설정 앱에서 직접 켤 수 있다.
    func skip() {
        defaults.set(true, forKey: Self.promptShownDefaultsKey)
    }

    /// 결과 화면에서 시스템 창이 닫히고 앱으로 돌아올 때마다 현재 상태를 다시 읽는다.
    func refresh() async {
        isLocationOn = permissions.isAlwaysLocationGranted
        isNotificationOn = await permissions.notificationPermission() == .granted
    }

    var needsSettings: Bool { !(isLocationOn && isNotificationOn) }
}
