//
//  Note.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/7/26.
//

import Foundation
import SwiftData

@Model
public final class Note {
    public var id: UUID = UUID()
    public var placeName: String = ""
    public var content: String = ""
    
    public var latitude: Double = 0.0
    public var longitude: Double = 0.0
    
    public var createdAt: Date = Date()
    public var unlockDate: Date = Date()
    public var isUnlocked: Bool = false
    public var unlockedAt: Date? = nil
    
    public var isShared: Bool = false
    public var cloudRecordName: String? = nil
    
    @Attribute(.externalStorage) public var photoData: Data? = nil
    public var isReceived: Bool = false
    public var senderName: String = ""

    public init(
        id: UUID = UUID(),
        placeName: String,
        content: String,
        latitude: Double,
        longitude: Double,
        createdAt: Date = Date(),
        unlockDate: Date,
        isUnlocked: Bool = false,
        unlockedAt: Date? = nil,
        isShared: Bool = false,
        cloudRecordName: String? = nil,
        photoData: Data? = nil,
        isReceived: Bool = false,
        senderName: String = "",
    ) {
        self.id = id
        self.placeName = placeName
        self.content = content
        self.latitude = latitude
        self.longitude = longitude
        self.createdAt = createdAt
        self.unlockDate = unlockDate
        self.isUnlocked = isUnlocked
        self.unlockedAt = unlockedAt
        self.isShared = isShared
        self.cloudRecordName = cloudRecordName
        self.photoData = photoData
        self.isReceived = isReceived
        self.senderName = senderName
    }
}
