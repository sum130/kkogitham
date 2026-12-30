//
//  RegionNameTests.swift
//  KkogithamTests
//

import Testing
import Foundation
@testable import Kkogitham

struct RegionNameFormatterTests {

    @Test func test_동이_있으면_동을_쓴다() {
        let name = RegionNameFormatter.name(subLocality: "성수동", locality: "성동구", administrativeArea: "서울특별시")
        #expect(name == "성수동")
    }

    @Test func test_법정동_번호표기는_뗀다() {
        let name = RegionNameFormatter.name(subLocality: "성수동2가", locality: "성동구", administrativeArea: "서울특별시")
        #expect(name == "성수동")
    }

    @Test func test_동이_없으면_구로_넘어간다() {
        let name = RegionNameFormatter.name(subLocality: nil, locality: "성동구", administrativeArea: "서울특별시")
        #expect(name == "성동구")
    }

    @Test func test_빈_문자열은_건너뛴다() {
        let name = RegionNameFormatter.name(subLocality: "  ", locality: "", administrativeArea: "서울특별시")
        #expect(name == "서울특별시")
    }

    @Test func test_모두_없으면_nil() {
        #expect(RegionNameFormatter.name(subLocality: nil, locality: nil, administrativeArea: nil) == nil)
    }
}

@MainActor
struct NoteMapViewModelRegionNameTests {

    @Test func test_위치를_재면_동네_이름을_보여준다() async {
        let viewModel = NoteMapViewModel(location: FakeLocation(), regionResolver: FakeResolver(name: "성수동"))
        await viewModel.refreshLocation()
        #expect(viewModel.regionName == "성수동")
    }

    @Test func test_이름을_못_구하면_nil로_둔다() async {
        let viewModel = NoteMapViewModel(location: FakeLocation(), regionResolver: FakeResolver(name: nil))
        await viewModel.refreshLocation()
        #expect(viewModel.regionName == nil)
    }

    @Test func test_다시_구하다_실패해도_이전_이름은_유지한다() async {
        let resolver = FakeResolver(name: "성수동")
        let viewModel = NoteMapViewModel(location: FakeLocation(), regionResolver: resolver)
        await viewModel.refreshLocation()
        resolver.name = nil
        await viewModel.refreshLocation()
        #expect(viewModel.regionName == "성수동")
    }

    @Test func test_위치_권한이_없으면_이름을_구하지_않는다() async {
        let resolver = FakeResolver(name: "성수동")
        let viewModel = NoteMapViewModel(location: FakeLocation(permission: .denied), regionResolver: resolver)
        await viewModel.refreshLocation()
        #expect(viewModel.regionName == nil)
        #expect(resolver.callCount == 0)
    }
}

@MainActor
private final class FakeLocation: LocationProviding {
    var permission: LocationPermission
    var lastSample: LocationSample?

    init(permission: LocationPermission = .granted) { self.permission = permission }

    func requestWhenInUse() {}
    func requestFreshSample() async -> LocationSample? {
        LocationSample(latitude: 37.5, longitude: 127.0, horizontalAccuracy: 5, timestamp: Date())
    }
}

@MainActor
private final class FakeResolver: RegionNameResolving {
    var name: String?
    private(set) var callCount = 0

    init(name: String?) { self.name = name }

    func regionName(at coordinate: Coordinate) async -> String? {
        callCount += 1
        return name
    }

    var address: String?
    func addressLine(at coordinate: Coordinate) async -> String? { address }
}
