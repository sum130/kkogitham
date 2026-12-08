//
//  UnlockEvaluatorTests.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/8/26.
//

import XCTest
@testable import Kkogitham

final class UnlockEvaluatorTests: XCTestCase {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let target = Coordinate(latitude: 37.5665, longitude: 126.9780)
    private let evaluator = UnlockEvaluator()
    
    
    private func sample(north: Double = 0, accuracy: Double = 10, age: TimeInterval = 1) -> LocationSample {
        LocationSample(
            latitude: target.latitude + north / 111_195,
            longitude: target.longitude,
            horizontalAccuracy: accuracy,
            timestamp: now.addingTimeInterval(-age)
        )
    }
    
    private func input(
        sample: LocationSample?,
        unlockDate: Date? = nil,
        permission: LocationPermission = .granted,
        alreadyUnlocked: Bool = false
    ) -> UnlockInput {
        UnlockInput(
            isAlreadyUnlocked: alreadyUnlocked,
            unlockDate: unlockDate ?? now.addingTimeInterval(-60),
            now: now,
            target: target,
            sample: sample,
            permission: permission
        )
    }
    
    func test_alreadyUnlocked_staysUnlocked_evenWithoutLocationOrPermission() {
        let state = evaluator.evaluate(input(sample: nil, permission: .denied, alreadyUnlocked: true))
        XCTAssertEqual(state, .unlocked)
    }
    
    func test_beforeReleaseDate_returnsRemainingSeconds() {
        let state = evaluator.evaluate(input(sample: sample(), unlockDate: now.addingTimeInterval(3600)))
        XCTAssertEqual(state, .beforeReleaseDate(remainingSeconds: 3600))
        XCTAssertEqual(state.phase, .sealed)
    }
    
    func test_permissionDenied_andNotDetermined() {
        XCTAssertEqual(evaluator.evaluate(input(sample: sample(), permission: .denied)), .permissionDenied)
        XCTAssertEqual(evaluator.evaluate(input(sample: sample(), permission: .notDetermined)), .permissionDenied)
    }
    
    func test_noSample_needsLocationCheck() {
        XCTAssertEqual(evaluator.evaluate(input(sample: nil)), .needsLocationCheck)
    }
    
    func test_staleSample_needsLocationCheck() {
        XCTAssertEqual(evaluator.evaluate(input(sample: sample(age: 31))), .needsLocationCheck)
        XCTAssertEqual(evaluator.evaluate(input(sample: sample(age: 29))), .unlocked)
    }
    
    func test_invalidAccuracy_needsLocationCheck() {
        XCTAssertEqual(evaluator.evaluate(input(sample: sample(accuracy: -1))), .needsLocationCheck)
    }
    
    func test_insideRadius_goodAccuracy_unlocked() {
        let state = evaluator.evaluate(input(sample: sample(north: 49, accuracy: 10)))
        XCTAssertEqual(state, .unlocked)
        XCTAssertEqual(state.phase, .opened)
    }
    
    func test_outsideRadius_goodAccuracy_outOfRange() {
        let state = evaluator.evaluate(input(sample: sample(north: 200, accuracy: 10)))
        guard case .outOfRange(let d) = state else { return XCTFail("expected outOfRange, got \(state)") }
        XCTAssertEqual(d, 200, accuracy: 1)
        XCTAssertEqual(state.phase, .waiting)
    }
    
    func test_justOutsideRadius_outOfRange() {
        let state = evaluator.evaluate(input(sample: sample(north: 51, accuracy: 10)))
        guard case .outOfRange = state else { return XCTFail("expected outOfRange, got \(state)") }
    }
    
    func test_poorAccuracy_nearTarget_insufficientAccuracy() {
        let state = evaluator.evaluate(input(sample: sample(north: 10, accuracy: 60)))
        XCTAssertEqual(state, .insufficientAccuracy(currentAccuracy: 60))
    }
    
    func test_poorAccuracy_butClearlyFar_outOfRange() {
        // 거리 500m, 오차 ±60m: 가장 유리하게 봐도 반경 밖
        let state = evaluator.evaluate(input(sample: sample(north: 500, accuracy: 60)))
        guard case .outOfRange = state else { return XCTFail("expected outOfRange, got \(state)") }
    }
    
    func test_accuracyExactlyAtLimit_isAllowed() {
        XCTAssertEqual(evaluator.evaluate(input(sample: sample(north: 10, accuracy: 30))), .unlocked)
        XCTAssertEqual(evaluator.evaluate(input(sample: sample(north: 10, accuracy: 31))),
                       .insufficientAccuracy(currentAccuracy: 31))
    }
    
    func test_customPolicy_changesRadius() {
        var policy = GeofencePolicy.provisional
        policy.unlockRadiusMeters = 100
        let custom = UnlockEvaluator(policy: policy)
        XCTAssertEqual(custom.evaluate(input(sample: sample(north: 80, accuracy: 10))), .unlocked)
        XCTAssertNotEqual(evaluator.evaluate(input(sample: sample(north: 80, accuracy: 10))), .unlocked)
    }
}
