//
//  NoteClusterer.swift
//  Kkogitham
//

import Foundation

struct ClusterPoint: Equatable, Sendable {
    let id: UUID
    let coordinate: Coordinate
}

struct NoteCluster: Equatable, Sendable, Identifiable {
    /// 묶인 점들의 id. 비어 있지 않고 첫 번째가 기준점
    var ids: [UUID]
    /// 묶인 점들의 평균 위치
    var center: Coordinate
    /// 기준점에서 가장 먼 점까지의 거리
    var spreadMeters: Double

    var id: UUID { ids[0] }
}

enum NoteClusterer {
    /// 앞에서부터 보면서 기준점이 radiusMeters 안인 묶음에 넣고, 없으면 새 묶음을 만든다.
    static func cluster(_ points: [ClusterPoint], radiusMeters: Double) -> [NoteCluster] {
        var groups: [[ClusterPoint]] = []

        for point in points {
            let index = groups.firstIndex {
                GeoMath.distanceMeters(from: $0[0].coordinate, to: point.coordinate) <= radiusMeters
            }
            if let index {
                groups[index].append(point)
            } else {
                groups.append([point])
            }
        }

        return groups.map { group in
            let count = Double(group.count)
            return NoteCluster(
                ids: group.map(\.id),
                center: Coordinate(
                    latitude: group.reduce(0) { $0 + $1.coordinate.latitude } / count,
                    longitude: group.reduce(0) { $0 + $1.coordinate.longitude } / count
                ),
                spreadMeters: group
                    .map { GeoMath.distanceMeters(from: group[0].coordinate, to: $0.coordinate) }
                    .max() ?? 0
            )
        }
    }
}
