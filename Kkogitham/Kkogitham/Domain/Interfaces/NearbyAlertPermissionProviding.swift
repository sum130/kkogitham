//
//  NearbyAlertPermissionProviding.swift
//  Kkogitham
//

import Foundation

enum NotificationPermission: Equatable {
    case notDetermined
    case granted
    case denied
}

/// 근처 알림에 필요한 권한(알림, 위치 "항상 허용")을 확인하고 요청한다.
@MainActor
protocol NearbyAlertPermissionProviding: AnyObject {
    /// 위치가 "항상 허용"인지
    var isAlwaysLocationGranted: Bool { get }
    /// "항상 허용"을 시스템 창으로 물어볼 수 있는 상태인지 ("사용 중에만 허용"일 때만 true)
    var canRequestAlwaysLocation: Bool { get }

    func notificationPermission() async -> NotificationPermission
    /// 시스템 알림 권한 창을 띄우고 결과를 돌려준다.
    func requestNotification() async -> Bool
    func requestAlwaysLocation()
}
