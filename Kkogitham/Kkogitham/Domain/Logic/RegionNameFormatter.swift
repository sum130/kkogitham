//
//  RegionNameFormatter.swift
//  Kkogitham
//

import Foundation

/// 주소 구성요소에서 지도 위에 보여 줄 동네 이름을 고른다.
enum RegionNameFormatter {
    static func name(subLocality: String?, locality: String?, administrativeArea: String?) -> String? {
        for candidate in [subLocality, locality, administrativeArea] {
            guard let trimmed = candidate?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else { continue }
            return strippingDongNumber(trimmed)
        }
        return nil
    }

    private static func strippingDongNumber(_ name: String) -> String {
        guard let range = name.range(of: #"\d+가$"#, options: .regularExpression) else { return name }
        let stripped = String(name[..<range.lowerBound])
        return stripped.isEmpty ? name : stripped
    }
}
