//
//  GeofenceModels.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/8/26.
//

import Foundation

struct Coordinate: Equatable, Sendable {
    var latitude: Double
    var longitude: Double
}

struct GeofenceTarget: Equatable, Sendable, Identifiable {
    /// 쪽지는 note.id.uuidString, 테스트 영역은 "test-..."
    let id: String
    let latitude: Double
    let longitude: Double
    let radiusMeters: Double
    
    var coordinate: Coordinate { Coordinate(latitude: latitude, longitude: longitude) }
    /// 실측 화면에서 직접 등록한 영역
    var isTest: Bool { id.hasPrefix("test-") }
}

struct LocationSample: Equatable, Sendable {
    let latitude: Double
    let longitude: Double
    let horizontalAccuracy: Double
    let timestamp: Date
    
    var coordinate: Coordinate { Coordinate(latitude: latitude, longitude: longitude) }
}
