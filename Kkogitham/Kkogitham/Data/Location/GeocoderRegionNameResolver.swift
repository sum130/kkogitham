//
//  GeocoderRegionNameResolver.swift
//  Kkogitham
//

import CoreLocation
import Foundation

/// `CLGeocoder`로 좌표의 동네 이름과 주소를 구한다. 언어는 기기 설정을 따른다.
@MainActor
final class GeocoderRegionNameResolver: RegionNameResolving {
    private let geocoder = CLGeocoder()

    func regionName(at coordinate: Coordinate) async -> String? {
        guard let placemark = await placemark(at: coordinate) else { return nil }
        return RegionNameFormatter.name(
            subLocality: placemark.subLocality,
            locality: placemark.locality,
            administrativeArea: placemark.administrativeArea
        )
    }

    func addressLine(at coordinate: Coordinate) async -> String? {
        guard let placemark = await placemark(at: coordinate) else { return nil }
        let part = KoreanAddressFormatter.roadPart(
            thoroughfare: placemark.thoroughfare,
            subThoroughfare: placemark.subThoroughfare,
            name: placemark.name,
            subLocality: placemark.subLocality
        )
        return AddressFormatter.line(
            province: placemark.administrativeArea,
            city: placemark.locality,
            district: placemark.subAdministrativeArea,
            road: part.road,
            number: part.number
        )
    }

    private func placemark(at coordinate: Coordinate) async -> CLPlacemark? {
        geocoder.cancelGeocode()
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        return try? await geocoder.reverseGeocodeLocation(location, preferredLocale: nil).first
    }
}
