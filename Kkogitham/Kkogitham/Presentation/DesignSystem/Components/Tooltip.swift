//
//  Tooltip.swift
//  Kkogitham
//

import SwiftUI

struct Tooltip: View {

    enum ArrowEdge {
        case top, bottom
    }

    private let message: String
    private let arrow: ArrowEdge

    init(_ message: String, arrow: ArrowEdge = .bottom) {
        self.message = message
        self.arrow = arrow
    }

    var body: some View {
        VStack(spacing: 0) {
            if arrow == .top {
                arrowShape
            }

            Text(message)
                .typography(.body3_m_14)
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.brandMain)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(Color.brandSub, in: RoundedRectangle(cornerRadius: Radius.r8))

            if arrow == .bottom {
                arrowShape
                    .rotationEffect(.degrees(180))
            }
        }
    }

    private var arrowShape: some View {
        TooltipArrow()
            .fill(Color.brandSub)
            .frame(width: 12, height: 6)
            .accessibilityHidden(true)
    }
}

private struct TooltipArrow: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
