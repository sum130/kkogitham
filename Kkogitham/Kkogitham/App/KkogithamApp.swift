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
    @Environment(\.scenePhase) private var scenePhase
    private let sharedModelContainer: ModelContainer
    private let nearbyAlertSync: NearbyAlertSyncUseCase
    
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
        let repository = SwiftDataNoteRepository(modelContext: sharedModelContainer.mainContext)
        let nearbyAlert = NearbyAlertUseCase(repository: repository, notifier: LocalNearbyAlertNotifier())
        LocationService.shared.onPlaceEntered = { nearbyAlert.handleEntry(at: $0) }

        // 알림용 지오펜스 목록을 다시 만드는 때: 저장·삭제·개봉(저장소 변경), 큰 이동·권한 변경, 앱이 켜질 때
        let sync = NearbyAlertSyncUseCase(
            repository: repository,
            location: LocationService.shared,
            registrar: LocationService.shared
        )
        self.nearbyAlertSync = sync
        LocationService.shared.onRefreshNeeded = { Task { await sync.refresh() } }
        Task {
            for await _ in NotificationCenter.default.notifications(named: ModelContext.didSave) {
                await sync.refresh()
            }
        }
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { Task { await nearbyAlertSync.refresh() } }
        }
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
