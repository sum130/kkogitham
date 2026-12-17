//
//  GeofenceRegistering.swift
//  Kkogitham
//

import Foundation

/// 캡슐 장소를 OS의 지역 모니터링에 등록하는 일. 구현은 Data(LocationService)에 있다.
@MainActor
protocol GeofenceRegistering: AnyObject {
    /// 캡슐 영역을 이 목록과 똑같이 맞춘다. 목록에 없는 기존 영역은 해제한다.
    func registerCapsuleRegions(_ targets: [GeofenceTarget])
}
