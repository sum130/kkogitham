//
//  Typography.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/21/26.
//

import SwiftUI

enum PretendardWeight: String {
    case semibold = "Pretendard-SemiBold"
    case regular = "Pretendard-Regular"
    case medium = "Pretendard-Medium"
    
    var systemWeight: UIFont.Weight {
        switch self {
        case .semibold: return .semibold
        case .regular:  return .regular
        case .medium:   return .medium
        }
    }
}

extension UIFont {
    static func pretendard(_ weight: PretendardWeight = .regular, size: CGFloat) -> UIFont {
        let name = weight.rawValue
        if let custom = UIFont(name: name, size: size) {
            return custom
        }
        return .systemFont(ofSize: size, weight: weight.systemWeight)
    }
    
    enum Pretendard {
        case head1_sb_24
        case head2_sb_20
        case sub1_m_18
        case body1_sb_16
        case body2_r_16
        case button_m_16
        case body3_m_14
        case body4_r_14
        case label_m_14
        case body5_sb_12
        
        
        var weight: PretendardWeight {
            switch self {
            case .sub1_m_18, .body3_m_14, .label_m_14, .button_m_16:
                return .medium
            case .body2_r_16, .body4_r_14:
                return .regular
            case .head1_sb_24, .head2_sb_20, .body1_sb_16, .body5_sb_12:
                return .semibold
            }
        }
        
        var size: CGFloat {
            switch self {
            case .head1_sb_24:   return 24
            case .head2_sb_20:   return 20
            case .sub1_m_18:    return 18
            case .body1_sb_16, .body2_r_16, .button_m_16:   return 16
            case .body3_m_14, .body4_r_14, .label_m_14:  return 14
            case .body5_sb_12:  return 12
            }
        }
        
        var font: UIFont {
            .pretendard(weight, size: size)
        }
        
        var letterSpacingPercent: CGFloat { -1.5 }
        
        var lineHeightPercent: CGFloat { 150 }
        
        var tracking: CGFloat {
            size * letterSpacingPercent / 100
        }
        
        var lineSpacing: CGFloat {
            max(0, size * lineHeightPercent / 100 - font.lineHeight)
        }
    }
    
    static var head1_sb_24: UIFont { Pretendard.head1_sb_24.font }
    static var head2_sb_20: UIFont { Pretendard.head2_sb_20.font }
    
    static var sub1_m_18: UIFont { Pretendard.sub1_m_18.font }
    
    static var body1_sb_16: UIFont { Pretendard.body1_sb_16.font }
    static var body2_r_16: UIFont { Pretendard.body2_r_16.font }
    static var button_m_16: UIFont { Pretendard.button_m_16.font }
    
    static var body3_m_14: UIFont { Pretendard.body3_m_14.font }
    static var body4_r_14: UIFont { Pretendard.body4_r_14.font }
    static var label_m_14: UIFont { Pretendard.label_m_14.font }
    
    static var body5_sb_12: UIFont { Pretendard.body5_sb_12.font }
    
}

extension View {
    /// 글꼴, 자간, 줄높이를 한 번에 적용 - `Text("--").typography(.head1_sb_24)`
    func typography(_ style: UIFont.Pretendard) -> some View {
        self
            .font(Font(style.font))
            .tracking(style.tracking)
            .lineSpacing(style.lineSpacing)
    }
}
