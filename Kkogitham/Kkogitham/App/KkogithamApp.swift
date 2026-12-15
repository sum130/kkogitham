//
//  KkogithamApp.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/7/26.
//

import SwiftUI
import SwiftData
import UserNotifications

@main
struct KkogithamApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    private let sharedModelContainer: ModelContainer
    
    init() {
        _ = LocationService.shared
        
        do {
            // 로컬 위치/지오펜싱 테스트: cloudKitDatabase = .none
            self.sharedModelContainer = try KkogithamModelContainer.create(
                isStoredInMemoryOnly: false,
                isCloudKitEnabled: false
            )
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }

        // 앱이 꺼진 상태에서 진입 이벤트로 깨어날 수 있어서, 시작할 때 바로 연결한다
        let nearbyAlert = NearbyAlertUseCase(
            repository: SwiftDataNoteRepository(modelContext: sharedModelContainer.mainContext),
            notifier: LocalNearbyAlertNotifier()
        )
        LocationService.shared.onPlaceEntered = { nearbyAlert.handleEntry(at: $0) }
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
    }
}

final class AppDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        return true
    }
    
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
}
