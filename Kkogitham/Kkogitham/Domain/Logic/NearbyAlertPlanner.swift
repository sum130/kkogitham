//
//  NearbyAlertPlanner.swift
//  Kkogitham
//

import Foundation

/// 근처 알림 판단에 필요한 캡슐 정보. 본문이나 장소명은 담지 않는다.
struct AlertCandidate: Equatable, Sendable {
    let id: UUID
    let coordinate: Coordinate
    let unlockDate: Date
    let isUnlocked: Bool
}

struct NearbyAlertPlanner {
    var policy: GeofencePolicy = .provisional
    var calendar: Calendar = .current

    /// 지오펜스에 등록할 장소 목록.
    /// 열람일이 된 곳을 먼저 채우고, 남은 자리를 아직인 곳으로 채운다. 각각 가까운 순
    func targets(for candidates: [AlertCandidate], origin: Coordinate, now: Date) -> [GeofenceTarget] {
        // 열람일이 이른 것부터 묶어야 장소의 기준점이 항상 같고, 열 수 있는 캡슐이 기준이 된다
        let unopened = candidates
            .filter { !$0.isUnlocked }
            .sorted { ($0.unlockDate, $0.id.uuidString) < ($1.unlockDate, $1.id.uuidString) }
        let byID = Dictionary(unopened.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let places = NoteClusterer.cluster(
            unopened.map { ClusterPoint(id: $0.id, coordinate: $0.coordinate) },
            radiusMeters: policy.placeGroupingRadiusMeters
        )

        var released: [GeofenceTarget] = []
        var upcoming: [GeofenceTarget] = []
        for place in places {
            guard let anchor = byID[place.id] else { continue }
            let target = GeofenceTarget(
                id: anchor.id.uuidString,
                latitude: anchor.coordinate.latitude,
                longitude: anchor.coordinate.longitude,
                radiusMeters: policy.notificationRadiusMeters
            )
            if now >= anchor.unlockDate {
                released.append(target)
            } else {
                upcoming.append(target)
            }
        }

        let first = GeofenceSelector.nearest(released, to: origin, limit: policy.maxRegions)
        let rest = GeofenceSelector.nearest(upcoming, to: origin, limit: policy.maxRegions - first.count)
        return first + rest
    }

    /// 장소에 들어왔을 때 알림 대상이 되는 캡슐. 비어 있으면 알리지 않는다.
    /// - Parameter lastNotifiedAt: 캡슐별 마지막 알림 시각
    func noteIDsToNotify(
        at placeCenter: Coordinate,
        candidates: [AlertCandidate],
        lastNotifiedAt: [UUID: Date],
        now: Date
    ) -> [UUID] {
        let openable = candidates.filter {
            !$0.isUnlocked
                && now >= $0.unlockDate
                && GeoMath.distanceMeters(from: placeCenter, to: $0.coordinate) <= policy.placeGroupingRadiusMeters
        }
        // 같은 장소는 날짜가 바뀌기 전까지 다시 알리지 않는다
        let notifiedToday = openable.contains { candidate in
            guard let last = lastNotifiedAt[candidate.id] else { return false }
            return calendar.isDate(last, inSameDayAs: now)
        }
        return notifiedToday ? [] : openable.map(\.id)
    }
}
