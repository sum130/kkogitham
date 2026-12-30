//
//  KoreanAddressFormatter.swift
//  Kkogitham
//

import Foundation

/// 지도에서 받은 주소 조각을 한 줄 도로명 주소로 합친다. ("서울특별시" → "서울", "경기도" → "경기")
enum KoreanAddressFormatter {
    private static let provinceShortNames: [String: String] = [
        "서울특별시": "서울", "부산광역시": "부산", "대구광역시": "대구", "인천광역시": "인천",
        "광주광역시": "광주", "대전광역시": "대전", "울산광역시": "울산", "세종특별자치시": "세종",
        "경기도": "경기", "강원도": "강원", "강원특별자치도": "강원", "충청북도": "충북", "충청남도": "충남",
        "전라북도": "전북", "전북특별자치도": "전북", "전라남도": "전남", "경상북도": "경북", "경상남도": "경남",
        "제주특별자치도": "제주",
    ]

    /// 시도, 시군구, 도로, 번호 순으로 합친다. 비었거나 앞 조각과 같은 조각은 뺀다. 아무것도 없으면 nil.
    static func format(province: String?, city: String?, district: String? = nil, road: String?, number: String?) -> String? {
        var parts: [String] = []
        for raw in [province.map(shortProvince), city.map(shortProvince), district, road, number] {
            let part = raw?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard !part.isEmpty, part != parts.last else { continue }
            parts.append(part)
        }
        guard parts.contains(where: { $0 != province.map(shortProvince) }) else { return nil }
        return parts.joined(separator: " ")
    }

    static func roadPart(
        thoroughfare: String?,
        subThoroughfare: String?,
        name: String?,
        subLocality: String?
    ) -> (road: String?, number: String?) {
        if let road = thoroughfare, !road.isEmpty { return (road, subThoroughfare) }
        if let name, !name.isEmpty, name != subLocality, name.count <= 20, name.contains(where: \.isNumber) {
            return (name, nil)
        }
        return (subLocality, subThoroughfare)
    }

    private static func shortProvince(_ name: String) -> String {
        provinceShortNames[name] ?? name
    }
}
