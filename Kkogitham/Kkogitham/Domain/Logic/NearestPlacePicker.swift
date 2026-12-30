//
//  NearestPlacePicker.swift
//  Kkogitham
//

import Foundation

/// 후보 중에서 기준 좌표에 가장 가까운 가게 이름을 고른다. 반경 밖이거나 이름이 빈 후보는 뺀다.
enum NearestPlacePicker {
    /// 반경 안의 가게를 가까운 순으로 돌려준다. 같은 이름은 하나로 묶고, 최대 limit개.
    static func rankedPlaces(
        among candidates: [PlaceCandidate],
        around origin: Coordinate,
        withinMeters radius: Double,
        limit: Int
    ) -> [PlaceCandidate] {
        let ranked = candidates
            .compactMap { candidate -> (place: PlaceCandidate, distance: Double)? in
                let name = candidate.name.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !name.isEmpty else { return nil }
                let distance = GeoMath.distanceMeters(from: origin, to: candidate.coordinate)
                var place = candidate
                place.name = name
                return distance <= radius ? (place, distance) : nil
            }
            .sorted { $0.distance < $1.distance }

        var seen = Set<String>()
        var places: [PlaceCandidate] = []
        for item in ranked where seen.insert(item.place.name).inserted {
            places.append(item.place)
            if places.count == limit { break }
        }
        return places
    }

    static func nearestName(
        among candidates: [PlaceCandidate],
        around origin: Coordinate,
        withinMeters radius: Double
    ) -> String? {
        candidates
            .compactMap { candidate -> (name: String, distance: Double)? in
                let name = candidate.name.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !name.isEmpty else { return nil }
                let distance = GeoMath.distanceMeters(from: origin, to: candidate.coordinate)
                return distance <= radius ? (name, distance) : nil
            }
            .min { $0.distance < $1.distance }?
            .name
    }
}
