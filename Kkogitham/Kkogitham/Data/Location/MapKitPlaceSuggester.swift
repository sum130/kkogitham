//
//  MapKitPlaceSuggester.swift
//  Kkogitham
//

import MapKit

@MainActor
final class MapKitPlaceSuggester: PlaceSuggesting {
    private static func roadAddress(of placemark: MKPlacemark) -> String? {
        guard let road = placemark.thoroughfare, !road.isEmpty else { return nil }
        return AddressFormatter.line(
            province: placemark.administrativeArea,
            city: placemark.locality,
            district: placemark.subAdministrativeArea,
            road: road,
            number: placemark.subThoroughfare
        )
    }

    func nearbyPlaces(around coordinate: Coordinate, radiusMeters: Double) async -> [PlaceCandidate] {
        let center = CLLocationCoordinate2D(latitude: coordinate.latitude, longitude: coordinate.longitude)
        let request = MKLocalPointsOfInterestRequest(center: center, radius: radiusMeters)
        guard let response = try? await MKLocalSearch(request: request).start() else { return [] }

        return response.mapItems.compactMap { item in
            guard let name = item.name else { return nil }
            let point = item.placemark.coordinate
            return PlaceCandidate(
                name: name,
                coordinate: Coordinate(latitude: point.latitude, longitude: point.longitude),
                address: Self.roadAddress(of: item.placemark)
            )
        }
    }
}
