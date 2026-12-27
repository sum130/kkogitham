//
//  FloatingTabBar.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/23/26.
//

import SwiftUI

struct FloatingTabBar: View {

    enum Tab: CaseIterable {
        case map, archive

        var title: String {
            switch self {
            case .map:     return "지도"
            case .archive: return "보관함"
            }
        }

        fileprivate var icon: Image {
            switch self {
            case .map:     return Image("지도")
            case .archive: return Image("보관함")
            }
        }
    }

    @Binding private var selection: Tab

    init(selection: Binding<Tab>) {
        self._selection = selection
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Tab.allCases, id: \.self) { tab in
                tabButton(tab)
            }
        }
        .background { barBackground }
    }

    private func tabButton(_ tab: Tab) -> some View {
        let isSelected = selection == tab

        return Button {
            selection = tab
        } label: {
            VStack(spacing: 4) {
                tab.icon
                    .resizable()
                    .scaledToFit()
                    .frame(width: 24, height: 24)

                Text(tab.title)
                    .typography(.body3_m_14)
            }
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .frame(width: 100, height: 52) .foregroundStyle(Color.brandDarken500)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // iOS 26 이상은 시스템 글래스(Liquid Glass), 이하 버전은 반투명 블러로 대신.
    @ViewBuilder
    private var barBackground: some View {
        if #available(iOS 26, *) {
            Color.clear
                .glassEffect(.regular, in: .capsule)
        } else {
            Capsule()
                .fill(.ultraThinMaterial)
                .shadow(color: .black.opacity(0.2), radius: 6.6, y: 2)
        }
    }
}
