//
//  Note.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/7/26.
//

import Foundation
import SwiftData
import CoreLocation

@Model
public final class Note {
    public var id: UUID = UUID()
    public var placeName: String = ""
    public var content: String = ""
    
    public var latitude: Double = 0.0
    public var longitude: Double = 0.0
    public var unlockRadiusMeters: Double = 50.0
    
    public var createdAt: Date = Date()
    public var unlockDate: Date = Date()
    public var isUnlocked: Bool = false
    public var unlockedAt: Date? = nil
    
    public var isShared: Bool = false
    public var cloudRecordName: String? = nil

    public init(
        id: UUID = UUID(),
        placeName: String,
        content: String,
        latitude: Double,
        longitude: Double,
        unlockRadiusMeters: Double = 50.0,
        createdAt: Date = Date(),
        unlockDate: Date,
        isUnlocked: Bool = false,
        unlockedAt: Date? = nil,
        isShared: Bool = false,
        cloudRecordName: String? = nil
    ) {
        self.id = id
        self.placeName = placeName
        self.content = content
        self.latitude = latitude
        self.longitude = longitude
        self.unlockRadiusMeters = unlockRadiusMeters
        self.createdAt = createdAt
        self.unlockDate = unlockDate
        self.isUnlocked = isUnlocked
        self.unlockedAt = unlockedAt
        self.isShared = isShared
        self.cloudRecordName = cloudRecordName
    }
}
