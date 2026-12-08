//
//  NoteState.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/8/26.
//

import Foundation

/// 타임캡슐(쪽지)의 실시간 해금 상태
public enum NoteState: Equatable, Sendable {
    
    /// 1. 설정한 열람 가능일이 아직 도래하지 않음
    case beforeReleaseDate(remainingSeconds: TimeInterval)
    /// 2. 날짜는 지났지만 아직 위치 확인 (위치가 없거나 너무 오래됨 -> 새 위치 요청 필요)
    case needsLocationCheck
    /// 3. 해금 반경 밖
    case outOfRange(distanceMeters: Double)
    /// 4. GPS 수평 정확도(horizontalAccuracy)가 기준치를 초과해 신뢰할 수 없음
    case insufficientAccuracy(currentAccuracy: Double)
    /// 5. 위치 권한이 없음 (미결정 포함)
    case permissionDenied
    /// 6. 모든 조건을 충족하여 열람 가능(또는 이미 개봉됨)
    case unlocked
    
    /// 사용자가 쪽지 본문을 볼 수 있는 상태인지 여부
    public var isAccessible: Bool {
        if case .unlocked = self { return true }
        return false
    }
    
    public enum Phase: Equatable, Sendable {
        case sealed, waiting, opened
    }
    
    public var phase: Phase {
        switch self {
        case .beforeReleaseDate: return .sealed
        case .unlocked: return .opened
        case .needsLocationCheck, .outOfRange, .insufficientAccuracy, .permissionDenied: return .waiting
        }
    }
}
