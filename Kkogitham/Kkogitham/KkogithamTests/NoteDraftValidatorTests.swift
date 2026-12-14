//
//  NoteDraftValidatorTests.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/11/26.
//

import XCTest
@testable import Kkogitham

final class NoteDraftValidatorTests: XCTestCase {
    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Seoul")!
        return c
    }()

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 0, _ min: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: min))!
    }

    private var now: Date { date(2026, 12, 10, 15, 30) }
    private var validator: NoteDraftValidator { NoteDraftValidator(calendar: calendar) }

    private func sample(accuracy: Double = 10) -> LocationSample {
        LocationSample(latitude: 37.5, longitude: 127.0, horizontalAccuracy: accuracy, timestamp: now)
    }

    private func draft(
        content: String = "안녕",
        unlockDate: Date? = nil,
        location: LocationSample? = nil,
        useDefaultLocation: Bool = true
    ) -> NoteDraft {
        NoteDraft(
            content: content,
            unlockDate: unlockDate ?? date(2026, 12, 11),
            location: useDefaultLocation ? sample() : location
        )
    }

    func test_earliestUnlockDate_isTomorrowMidnight() {
        XCTAssertEqual(validator.earliestUnlockDate(now: now), date(2026, 12, 11))
    }

    func test_earliestUnlockDate_sameDayAllowed() {
        var v = validator
        v.allowsSameDayUnlock = true
        XCTAssertEqual(v.earliestUnlockDate(now: now), date(2026, 12, 10))
    }

    func test_normalizedUnlockDate_dropsTime() {
        XCTAssertEqual(validator.normalizedUnlockDate(date(2026, 12, 12, 18, 20)), date(2026, 12, 12))
    }

    func test_validDraft_hasNoIssues() {
        XCTAssertEqual(validator.validate(draft(), now: now), [])
    }

    func test_tomorrowWithTimeOfDay_isValid() {
        XCTAssertEqual(validator.validate(draft(unlockDate: date(2026, 12, 11, 14, 0)), now: now), [])
    }

    func test_todayIsTooEarly_evenAtEndOfDay() {
        let issues = validator.validate(draft(unlockDate: date(2026, 12, 10, 23, 59)), now: now)
        XCTAssertEqual(issues, [.unlockDateTooEarly])
    }

    func test_emptyContent_whitespaceOnly() {
        XCTAssertEqual(validator.validate(draft(content: "  \n "), now: now), [.emptyContent])
    }

    func test_contentLengthBoundary() {
        XCTAssertEqual(validator.validate(draft(content: String(repeating: "가", count: 200)), now: now), [])
        XCTAssertEqual(
            validator.validate(draft(content: String(repeating: "가", count: 201)), now: now),
            [.contentTooLong(max: 200)]
        )
    }

    func test_noLocation() {
        XCTAssertEqual(validator.validate(draft(location: nil, useDefaultLocation: false), now: now), [.noLocation])
    }

    func test_invalidAccuracy_isNoLocation() {
        XCTAssertEqual(validator.validate(draft(location: sample(accuracy: -1), useDefaultLocation: false), now: now), [.noLocation])
    }

    func test_accuracyBoundary() {
        XCTAssertEqual(validator.validate(draft(location: sample(accuracy: 30), useDefaultLocation: false), now: now), [])
        XCTAssertEqual(
            validator.validate(draft(location: sample(accuracy: 31), useDefaultLocation: false), now: now),
            [.poorAccuracy(current: 31)]
        )
    }

    func test_multipleIssues_keepOrder() {
        let issues = validator.validate(draft(content: "", location: nil, useDefaultLocation: false), now: now)
        XCTAssertEqual(issues, [.emptyContent, .noLocation])
    }
}
