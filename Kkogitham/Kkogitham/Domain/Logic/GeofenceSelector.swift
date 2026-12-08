//
//  GeofenceSelector.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/8/26.
//

import Foundation

enum GeofenceSelector {
    /// 기준 위치에서 가까운 순으로 최대 limit개 선택 (거리 같으면 id 순)
    static func nearest(_ targets: [GeofenceTarget], to origin: Coordinate, limit: Int = 18) -> [GeofenceTarget] {
        guard limit > 0 else { return [] }
        return targets
            .map { ($0, GeoMath.distanceMeters(from: origin, to: $0.coordinate)) }
            .sorted { $0.1 != $1.1 ? $0.1 < $1.1 : $0.0.id < $1.0.id }
            .prefix(limit)
            .map(\.0)
    }
    
    struct Plan: Equatable {
        var start: [GeofenceTarget]     // 새로 등록하거나 값이 바뀐 것
        var stop: [String]              // 해제할 id
    }
    
    /// 현재 등록 목록과 원하는 목록을 비교해 최소 변경만 계산
    static func plan(current: [GeofenceTarget], desired: [GeofenceTarget]) -> Plan {
        let currentByID = Dictionary(current.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let desiredIDs = Set(desired.map(\.id))
        return Plan(
            start: desired.filter { currentByID[$0.id] != $0 },
            stop: current.map(\.id).filter { !desiredIDs.contains($0) }.sorted()
        )
    }
}
