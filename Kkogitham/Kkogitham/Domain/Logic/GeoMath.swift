//
//  GeoMath.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/8/26.
//

import Foundation

enum GeoMath {
    private static let earthRadiusMeters = 6_371_000.0
    
    static func distanceMeters(from a: Coordinate, to b: Coordinate) -> Double {
        let lat1 = a.latitude * .pi / 180
        let lat2 = b.latitude * .pi / 180
        let dLat = (b.latitude - a.latitude) * .pi / 180
        let dLon = (b.longitude - a.longitude) * .pi / 180
        let h = sin(dLat / 2) * sin(dLat / 2) + cos(lat1) * cos(lat2) * sin(dLon / 2) * sin(dLon / 2)
        return 2 * earthRadiusMeters * asin(min(1, sqrt(h)))
    }
}
