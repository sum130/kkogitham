//
//  CapsuleOrb.swift
//  Kkogitham
//

import SwiftUI

extension Color {
    static let capsulePurple = Color(red: 0.44, green: 0.35, blue: 0.82)
}

/// 캡슐 구슬
struct CapsuleOrb: View {
    let isLocked: Bool
    var size: CGFloat = 36
    /// 지정하지 않으면 잠김 여부에 따라 정한다
    var tint: Color? = nil

    private var color: Color {
        tint ?? (isLocked ? Color(.systemGray4) : Color(red: 0.72, green: 0.56, blue: 0.86))
    }

    var body: some View {
        Circle()
            .fill(
                RadialGradient(
                    colors: [color.opacity(0.45), color],
                    center: UnitPoint(x: 0.35, y: 0.3),
                    startRadius: 0,
                    endRadius: size * 0.75
                )
            )
            .overlay(alignment: .topLeading) {
                Circle()
                    .fill(.white.opacity(0.9))
                    .frame(width: size * 0.18, height: size * 0.18)
                    .offset(x: size * 0.22, y: size * 0.18)
            }
            .overlay {
                if isLocked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: size * 0.34, weight: .bold))
                        .foregroundStyle(Color(.darkGray))
                }
            }
            .overlay(Circle().stroke(.white, lineWidth: 3))
            .frame(width: size, height: size)
            .shadow(color: .black.opacity(0.18), radius: 6, y: 3)
    }
}
