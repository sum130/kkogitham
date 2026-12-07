//
//  NoteRepository.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/8/26.
//

import Foundation

@MainActor
public protocol NoteRepository {
    func fetchAllNotes() throws -> [Note]
    func fetchNote(by id: UUID) throws -> Note?
    func save(_ note: Note) throws
    func markAsUnlocked(id: UUID, at date: Date) throws
    func delete(_ note: Note) throws
}
