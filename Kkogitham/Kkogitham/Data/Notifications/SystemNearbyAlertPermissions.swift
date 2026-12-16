//
//  SystemNearbyAlertPermissions.swift
//  Kkogitham
//

import Foundation
import CoreLocation
import UserNotifications

@MainActor
final class SystemNearbyAlertPermissions: NearbyAlertPermissionProviding {
    private let location: LocationService

    init(location: LocationService = .shared) {
        self.location = location
    }

    var isAlwaysLocationGranted: Bool { location.authorization == .authorizedAlways }
    var canRequestAlwaysLocation: Bool { location.authorization == .authorizedWhenInUse }

    func notificationPermission() async -> NotificationPermission {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        switch settings.authorizationStatus {
        case .notDetermined: return .notDetermined
        case .denied: return .denied
        default: return .granted
        }
    }

    func requestNotification() async -> Bool {
        (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func requestAlwaysLocation() {
        location.requestAlways()
    }
}
