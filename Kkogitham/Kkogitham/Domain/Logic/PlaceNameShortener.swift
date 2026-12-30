//
//  PlaceNameShortener.swift
//  Kkogitham
//

import Foundation

enum PlaceNameShortener {
    static func shorten(_ name: String, maxLength: Int) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count > maxLength else { return trimmed }

        var candidate = trimmed
        for separator in [" - ", " – ", "("] {
            if let range = candidate.range(of: separator) {
                let head = String(candidate[..<range.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
                if !head.isEmpty { candidate = head }
            }
        }
        guard candidate.count > maxLength else { return candidate }

        let limited = String(candidate.prefix(maxLength))
        if let space = limited.lastIndex(of: " ") {
            let head = String(limited[..<space]).trimmingCharacters(in: .whitespacesAndNewlines)
            if !head.isEmpty { return head }
        }
        return limited
    }
}
