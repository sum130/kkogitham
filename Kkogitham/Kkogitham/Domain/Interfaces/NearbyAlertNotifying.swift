//
//  NearbyAlertNotifying.swift
//  Kkogitham
//

/// 근처 캡슐 알림을 내보낸다. 장소명, 본문, 좌표는 넘기지 않는다.
@MainActor
protocol NearbyAlertNotifying {
    func notifyNearbyCapsule()
}
