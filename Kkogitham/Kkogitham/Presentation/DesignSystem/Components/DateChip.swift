//
//  DateChip.swift
//  Kkogitham
//

import SwiftUI

struct DateChip: View {

    enum Kind: CaseIterable {
        case sevenDays, thirtyDays, oneYear, custom

        var title: String {
            switch self {
            case .sevenDays:  return "7일 후"
            case .thirtyDays: return "30일 후"
            case .oneYear:    return "1년 후"
            case .custom:     return "직접 설정"
            }
        }
    }

    private let kind: Kind
    private let isSelected: Bool
    private let action: () -> Void

    init(_ kind: Kind, isSelected: Bool, action: @escaping () -> Void) {
        self.kind = kind
        self.isSelected = isSelected
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(kind.title)
                .typography(.body3_m_14)
                .foregroundStyle(isSelected ? Color.brandLighten100 : Color.brandMain)
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(isSelected ? Color.brandMain : Color.brandSub, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
