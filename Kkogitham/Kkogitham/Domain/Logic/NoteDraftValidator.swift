//
//  NoteDraftValidator.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/11/26.
//

import Foundation

struct NoteDraft: Equatable, Sendable {
    var placeName: String = ""
    var content: String = ""
    var unlockDate: Date
    var location: LocationSample?
}

enum NoteDraftIssue: Equatable, Sendable {
    case emptyContent
    case contentTooLong(max: Int)
    case unlockDateTooEarly
    case noLocation
    case poorAccuracy(current: Double)
}

struct NoteDraftValidator {
    static let maxContentLength = 200
    
    var policy: GeofencePolicy = .provisional
    var calendar: Calendar = .current
    var allowsSameDayUnlock = false     //DEBUG 에서 오늘 열람 가능 시에만 true
    
    func earliestUnlockDate(now: Date) -> Date {
        let today = calendar.startOfDay(for: now)
        if allowsSameDayUnlock { return today }
        return calendar.date(byAdding: .day, value: 1, to: today) ?? today.addingTimeInterval(86_400)
     }
    
    func normalizedUnlockDate(_ date: Date) -> Date {
        calendar.startOfDay(for: date)
    }
    
    func validate(_ draft: NoteDraft, now: Date) -> [NoteDraftIssue] {
        var issues: [NoteDraftIssue] = []
        
        let trimmed = draft.content.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            issues.append(.emptyContent)
        } else if trimmed.count > Self.maxContentLength {
            issues.append(.contentTooLong(max: Self.maxContentLength))
        }
        
        if normalizedUnlockDate(draft.unlockDate) < earliestUnlockDate(now: now) {
            issues.append(.unlockDateTooEarly)
        }
        
        if let sample = draft.location, sample.horizontalAccuracy >= 0 {
            if sample.horizontalAccuracy > policy.maxAccuracyMeters {
                issues.append(.poorAccuracy(current: sample.horizontalAccuracy))
            }
        } else {
            issues.append(.noLocation)
        }
        
        return issues
    }
}
