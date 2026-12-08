//
//  UnlockEvaluator.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/8/26.
//

import Foundation

enum LocationPermission: Equatable, Sendable {
    case notDetermined
    case denied
    case granted
}

struct UnlockInput: Sendable {
    var isAlreadyUnlocked: Bool
    var unlockDate: Date
    var now: Date
    var target: Coordinate
    var sample: LocationSample?
    var permission: LocationPermission
}

struct UnlockEvaluator {
    var policy: GeofencePolicy = .provisional
    
    func evaluate(_ input: UnlockInput) -> NoteState {
        if input.isAlreadyUnlocked { return .unlocked }
        
        if input.now < input.unlockDate {
            return .beforeReleaseDate(remainingSeconds: input.unlockDate.timeIntervalSince(input.now))
        }
        
        guard input.permission == .granted else { return .permissionDenied }
        
        
        guard let sample = input.sample, sample.horizontalAccuracy >= 0 else {
            return .needsLocationCheck
        }
        let age = max(0, input.now.timeIntervalSince(sample.timestamp))
        guard age <= policy.maxSampleAgeSeconds else { return .needsLocationCheck }
        
        let distance = GeoMath.distanceMeters(from: sample.coordinate, to: input.target)
        let accuracy = sample.horizontalAccuracy
        
        if distance - accuracy > policy.unlockRadiusMeters {
            return .outOfRange(distanceMeters: distance)
        }
        if accuracy > policy.maxAccuracyMeters {
            return .insufficientAccuracy(currentAccuracy: accuracy)
        }
        return distance <= policy.unlockRadiusMeters ? .unlocked : .outOfRange(distanceMeters: distance)
    }
}
