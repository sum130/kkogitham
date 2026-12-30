//
//  PlaceSuggesting.swift
//  Kkogitham
//

import Foundation

/// 주변 가게 후보. 이름, 위치,  도로명 주소.
struct PlaceCandidate: Equatable, Sendable {
    var name: String
    let coordinate: Coordinate
    var address: String?

    init(name: String, coordinate: Coordinate, address: String? = nil) {
        self.name = name
        self.coordinate = coordinate
        self.address = address
    }
}

/// 지도 하단 카드에 보여 줄 가게. 이름은 입력 제한에 맞춰 줄인 값.
struct PlaceOption: Equatable, Identifiable {
    let name: String
    let address: String?
    var id: String { name }
}

/// 좌표 주변의 가게를 찾는다. 못 찾거나 실패하면 빈 배열.
@MainActor
protocol PlaceSuggesting: AnyObject {
    func nearbyPlaces(around coordinate: Coordinate, radiusMeters: Double) async -> [PlaceCandidate]
}
