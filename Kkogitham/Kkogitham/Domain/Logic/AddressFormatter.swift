//
//  AddressFormatter.swift
//  Kkogitham
//

import Foundation

enum AddressFormatter {
    static func line(province: String?, city: String?, district: String?, road: String?, number: String?) -> String? {
        guard let road, !road.isEmpty else { return nil }
        guard containsHangul(road) else {
            let street = [number, road].compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " ")
            var parts = [street]
            for part in [district, city, province] {
                let trimmed = part?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                if !trimmed.isEmpty, trimmed != parts.last { parts.append(trimmed) }
            }
            return parts.joined(separator: ", ")
        }
        return KoreanAddressFormatter.format(province: province, city: city, district: district, road: road, number: number)
    }

    private static func containsHangul(_ text: String) -> Bool {
        text.unicodeScalars.contains { (0xAC00...0xD7A3).contains($0.value) }
    }
}
