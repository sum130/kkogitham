//
//  KkogithamApp.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/7/26.
//

import SwiftUI
import SwiftData

@main
struct KkogithamApp: App {
    private let sharedModelContainer: ModelContainer

    init() {
        do {
            // 로컬 위치/지오펜싱 테스트: cloudKitDatabase = .none
            self.sharedModelContainer = try KkogithamModelContainer.create(
                isStoredInMemoryOnly: false,
                isCloudKitEnabled: false
            )
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(sharedModelContainer)
    }
}
