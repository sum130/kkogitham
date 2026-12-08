//
//  GeofenceSelectorTests.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/8/26.
//

import XCTest
@testable import Kkogitham

final class GeofenceSelectorTests: XCTestCase {
    private let origin = Coordinate(latitude: 37.5665, longitude: 126.9780)
    
    private func target(_ id: String, northMeters: Double, radius: Double = 100) -> GeofenceTarget {
        GeofenceTarget(
            id: id,
            latitude: origin.latitude + northMeters / 111_195,
            longitude: origin.longitude,
            radiusMeters: radius
        )
    }
    
    func test_distance_isAboutRight() {
        let t = target("x", northMeters: 100)
        let d = GeoMath.distanceMeters(from: origin, to: t.coordinate)
        XCTAssertEqual(d, 100, accuracy: 1)
    }
    
    func test_nearest_picksClosestFirst_andLimits() {
        let targets = (1...30).map { target("t\($0)", northMeters: Double($0) * 100) }.shuffled()
        let result = GeofenceSelector.nearest(targets, to: origin, limit: 18)
        XCTAssertEqual(result.count, 18)
        XCTAssertEqual(result.first?.id, "t1")
        XCTAssertEqual(result.last?.id, "t18")
    }
    
    func test_nearest_returnsAll_whenFewerThanLimit() {
        let targets = [target("a", northMeters: 300), target("b", northMeters: 100)]
        XCTAssertEqual(GeofenceSelector.nearest(targets, to: origin, limit: 18).map(\.id), ["b", "a"])
    }
    
    func test_plan_startsNewAndStopsRemoved() {
        let current = [target("b", northMeters: 100), target("c", northMeters: 200)]
        let desired = [target("a", northMeters: 50), target("b", northMeters: 100)]
        let plan = GeofenceSelector.plan(current: current, desired: desired)
        XCTAssertEqual(plan.start.map(\.id), ["a"])
        XCTAssertEqual(plan.stop, ["c"])
    }
    
    func test_plan_restartsWhenRadiusChanges() {
        let current = [target("a", northMeters: 100, radius: 100)]
        let desired = [target("a", northMeters: 100, radius: 150)]
        let plan = GeofenceSelector.plan(current: current, desired: desired)
        XCTAssertEqual(plan.start.map(\.id), ["a"])
        XCTAssertTrue(plan.stop.isEmpty)
    }
}
