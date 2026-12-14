//
//  GeofencePolicy.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/8/26.
//

import Foundation

/// 최초 실측 기반의 임시값. 추가 테스트 진행 예정
struct GeofencePolicy: Equatable, Sendable {
    var notificationRadiusMeters: Double = 150
    var unlockRadiusMeters: Double = 50
    var maxAccuracyMeters: Double = 30
    var maxSampleAgeSeconds: Double = 30
    /// 쪽지를 저장할 때 다시 측정하지 않고 쓸 수 있는 샘플의 최대 나이
    var maxSampleAgeForSaveSeconds: Double = 60
    var maxRegions: Int = 18
    
    static let provisional = GeofencePolicy()
}
