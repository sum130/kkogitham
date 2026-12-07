//
//  SwiftDataNoteRepository.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/8/26.
//

import Foundation
import SwiftData

/// cloudKitDatabase: .none -> isCloudKitEnabled = true로 전환 시 .automatic으로 전환
public enum KkogithamModelContainer {
    public static func create(
        isStoredInMemoryOnly: Bool = false,
        isCloudKitEnabled: Bool = false
    ) throws -> ModelContainer {
        let schema = Schema([Note.self])
        
        let cloudKitDatabase: ModelConfiguration.CloudKitDatabase =
            isCloudKitEnabled ? .automatic : .none
        
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: isStoredInMemoryOnly,
            cloudKitDatabase: cloudKitDatabase
        )
        
        return try ModelContainer(for: schema, configurations: [configuration])
    }
}

@MainActor
public final class SwiftDataNoteRepository: NoteRepository {
    private let modelContext: ModelContext

    public init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    public func fetchAllNotes() throws -> [Note] {
        let descriptor = FetchDescriptor<Note>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return try modelContext.fetch(descriptor)
    }

    public func fetchNote(by id: UUID) throws -> Note? {
        let predicate = #Predicate<Note> { $0.id == id }
        var descriptor = FetchDescriptor<Note>(predicate: predicate)
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }

    public func save(_ note: Note) throws {
        modelContext.insert(note)
        try modelContext.save()
    }

    public func markAsUnlocked(id: UUID, at date: Date = Date()) throws {
        guard let note = try fetchNote(by: id) else { return }
        if !note.isUnlocked {
            note.isUnlocked = true
            note.unlockedAt = date
            try modelContext.save()
        }
    }

    public func delete(_ note: Note) throws {
        modelContext.delete(note)
        try modelContext.save()
    }
}
