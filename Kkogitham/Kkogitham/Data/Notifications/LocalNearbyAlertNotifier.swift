//
//  LocalNearbyAlertNotifier.swift
//  Kkogitham
//

import Foundation
import UserNotifications

struct LocalNearbyAlertNotifier: NearbyAlertNotifying {
    func notifyNearbyCapsule() {
        let content = UNMutableNotificationContent()
        content.title = "근처에 열 수 있는 캡슐이 있어요"
        content.body = "앱을 열어 확인해 보세요"
        content.sound = .default
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}
