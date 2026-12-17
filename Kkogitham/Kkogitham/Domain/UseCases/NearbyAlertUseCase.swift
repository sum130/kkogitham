//
//  NearbyAlertUseCase.swift
//  Kkogitham
//

import Foundation

extension AlertCandidate {
    init(note: Note) {
        self.init(
            id: note.id,
            coordinate: Coordinate(latitude: note.latitude, longitude: note.longitude),
            unlockDate: note.unlockDate,
            isUnlocked: note.isUnlocked
        )
    }
}

/// 장소에 들어왔을 때 저장된 캡슐을 읽어 알릴지 정하고, 알린 시각을 기록한다.
@MainActor
struct NearbyAlertUseCase {
    static let lastNotifiedDefaultsKey = "kkogitham.lastNotifiedAt"

    let repository: any NoteRepository
    let notifier: any NearbyAlertNotifying
    var planner = NearbyAlertPlanner()
    var defaults: UserDefaults = .standard
    var now: () -> Date = { Date() }

    func handleEntry(at placeCenter: Coordinate) {
        guard let notes = try? repository.fetchAllNotes() else { return }

        var stored = defaults.dictionary(forKey: Self.lastNotifiedDefaultsKey) as? [String: Date] ?? [:]
        var lastNotifiedAt: [UUID: Date] = [:]
        for (key, date) in stored {
            if let id = UUID(uuidString: key) { lastNotifiedAt[id] = date }
        }

        let date = now()
        let ids = planner.noteIDsToNotify(
            at: placeCenter,
            candidates: notes.map(AlertCandidate.init(note:)),
            lastNotifiedAt: lastNotifiedAt,
            now: date
        )
        guard !ids.isEmpty else { return }

        notifier.notifyNearbyCapsule()
        for id in ids { stored[id.uuidString] = date }
        defaults.set(stored, forKey: Self.lastNotifiedDefaultsKey)
    }
}
