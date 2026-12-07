//
//  Note.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/7/26.
//

import Foundation
import SwiftData

@Model
final class Note {
    // CloudKit 추후 연동을 대비해 모든 필드에 기본값 지정 & @Attribute(.unique) 미사용
    var id: UUID = UUID()
    var latitude: Double = 0.0
    var longitude: Double = 0.0
    var placeName: String = ""
    var content: String = ""
    
    @Attribute(.externalStorage)
    var photoData: Data?
    
    var themeRawValue: String = "classic"
    var createdAt: Date = Date()
    var unlockDate: Date?
    var isUnlocked: Bool = false
    var unlockedAt: Date?
    var weatherSummary: String?
    
    // 친구 공유 대비 필드 (1차적으로 로컬 테스트용으로 활용)
    var isShared: Bool = false
    var isReceived: Bool = false
    var senderName: String?

    init(
        latitude: Double,
        longitude: Double,
        placeName: String,
        content: String,
        photoData: Data? = nil,
        themeRawValue: String = "classic",
        unlockDate: Date? = nil,
        weatherSummary: String? = nil,
        isShared: Bool = false,
        isReceived: Bool = false,
        senderName: String? = nil
    ) {
        self.id = UUID()
        self.latitude = latitude
        self.longitude = longitude
        self.placeName = placeName
        self.content = content
        self.photoData = photoData
        self.themeRawValue = themeRawValue
        self.createdAt = Date()
        self.unlockDate = unlockDate
        self.isUnlocked = false
        self.weatherSummary = weatherSummary
        self.isShared = isShared
        self.isReceived = isReceived
        self.senderName = senderName
    }
}
