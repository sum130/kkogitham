//
//  PlaceSuggestionTests.swift
//  KkogithamTests
//

import XCTest
@testable import Kkogitham

private let origin = Coordinate(latitude: 37.5446, longitude: 127.0557)

/// 기준에서 북쪽으로 meters만큼 떨어진 좌표 (위도 1도 ≈ 111,000m)
private func north(_ meters: Double) -> Coordinate {
    Coordinate(latitude: origin.latitude + meters / 111_000, longitude: origin.longitude)
}

final class NearestPlacePickerTests: XCTestCase {

    func test_가장_가까운_가게_이름을_고른다() {
        let name = NearestPlacePicker.nearestName(
            among: [
                PlaceCandidate(name: "먼 가게", coordinate: north(40)),
                PlaceCandidate(name: "가까운 가게", coordinate: north(10)),
            ],
            around: origin, withinMeters: 50
        )
        XCTAssertEqual(name, "가까운 가게")
    }

    func test_반경_밖이면_고르지_않는다() {
        let name = NearestPlacePicker.nearestName(
            among: [PlaceCandidate(name: "먼 가게", coordinate: north(80))],
            around: origin, withinMeters: 50
        )
        XCTAssertNil(name)
    }

    func test_빈_이름은_건너뛴다() {
        let name = NearestPlacePicker.nearestName(
            among: [
                PlaceCandidate(name: "  ", coordinate: north(5)),
                PlaceCandidate(name: "넘버즈인 베이커리", coordinate: north(20)),
            ],
            around: origin, withinMeters: 50
        )
        XCTAssertEqual(name, "넘버즈인 베이커리")
    }

    func test_후보가_없으면_nil() {
        XCTAssertNil(NearestPlacePicker.nearestName(among: [], around: origin, withinMeters: 50))
    }
}

@MainActor
private final class SuggestFakeLocation: LocationProviding {
    var permission: LocationPermission = .granted
    var lastSample: LocationSample?
    func requestWhenInUse() {}
    private(set) var sampleRequestCount = 0
    func requestFreshSample() async -> LocationSample? {
        sampleRequestCount += 1
        return LocationSample(latitude: origin.latitude, longitude: origin.longitude, horizontalAccuracy: 5, timestamp: Date())
    }
}

@MainActor
private final class SuggestFakeRepository: NoteRepository {
    func fetchAllNotes() throws -> [Note] { [] }
    func fetchNote(by id: UUID) throws -> Note? { nil }
    func save(_ note: Note) throws {}
    func markAsUnlocked(id: UUID, at date: Date) throws {}
    func delete(_ note: Note) throws {}
}

@MainActor
private final class FakeSuggester: PlaceSuggesting {
    var places: [PlaceCandidate]
    private(set) var callCount = 0
    init(_ places: [PlaceCandidate]) { self.places = places }
    func nearbyPlaces(around coordinate: Coordinate, radiusMeters: Double) async -> [PlaceCandidate] {
        callCount += 1
        return places
    }
}

@MainActor
final class DropComposeInitialPlaceTests: XCTestCase {

    private func makeVM(initial: String = "") -> DropComposeViewModel {
        DropComposeViewModel(
            repository: SuggestFakeRepository(),
            location: SuggestFakeLocation(),
            initialPlaceName: initial,
            permissionPromptTimeout: 0,
            defaults: UserDefaults(suiteName: "InitialPlaceTests-\(UUID().uuidString)")!
        )
    }

    func test_고른_가게_이름으로_시작한다() {
        XCTAssertEqual(makeVM(initial: "넘버즈인 베이커리").placeName, "넘버즈인 베이커리")
    }

    func test_직접_입력이면_빈_이름으로_시작한다() {
        XCTAssertEqual(makeVM().placeName, "")
    }

    func test_시작_이름이_너무_길면_제한_길이로_자른다() {
        let vm = makeVM(initial: String(repeating: "가", count: 50))
        XCTAssertEqual(vm.placeName.count, DropComposeViewModel.maxPlaceNameLength)
    }
}

@MainActor
final class NoteMapNearbyPlacesTests: XCTestCase {

    private func makeVM(_ suggester: FakeSuggester?) -> NoteMapViewModel {
        NoteMapViewModel(location: SuggestFakeLocation(), placeSuggester: suggester, permissionPromptTimeout: 0)
    }

    func test_위치를_재면_가까운_순으로_주변_가게를_모은다() async {
        let vm = makeVM(FakeSuggester([
            PlaceCandidate(name: "둘째", coordinate: north(30), address: "회기로 2"),
            PlaceCandidate(name: "첫째", coordinate: north(10), address: "회기로 1"),
        ]))
        await vm.refreshLocation()
        XCTAssertEqual(vm.nearbyPlaces.map(\.name), ["첫째", "둘째"])
        XCTAssertEqual(vm.nearbyPlaces.first?.address, "회기로 1")
    }

    func test_가게가_없으면_빈_목록() async {
        let vm = makeVM(FakeSuggester([]))
        await vm.refreshLocation()
        XCTAssertTrue(vm.nearbyPlaces.isEmpty)
    }

    func test_가게_이름이_너무_길면_제한_길이로_줄인다() async {
        let vm = makeVM(FakeSuggester([PlaceCandidate(name: "No-brand Burger - KyungheeUniversity", coordinate: north(5))]))
        await vm.refreshLocation()
        XCTAssertEqual(vm.nearbyPlaces.first?.name, "No-brand Burger")
    }

    func test_검색_객체가_없으면_빈_목록() async {
        let vm = makeVM(nil)
        await vm.refreshLocation()
        XCTAssertTrue(vm.nearbyPlaces.isEmpty)
    }

    func test_현재_위치의_주소를_구한다() async {
        let resolver = AddressResolver(address: "서울 동대문구 회기로 144")
        let vm = NoteMapViewModel(location: SuggestFakeLocation(), regionResolver: resolver, permissionPromptTimeout: 0)
        await vm.refreshLocation()
        XCTAssertEqual(vm.currentAddress, "서울 동대문구 회기로 144")
    }

    func test_주소를_못_구하면_nil() async {
        let vm = NoteMapViewModel(location: SuggestFakeLocation(), regionResolver: AddressResolver(address: nil), permissionPromptTimeout: 0)
        await vm.refreshLocation()
        XCTAssertNil(vm.currentAddress)
    }
}

@MainActor
private final class AddressResolver: RegionNameResolving {
    let address: String?
    init(address: String?) { self.address = address }
    func regionName(at coordinate: Coordinate) async -> String? { "회기동" }
    func addressLine(at coordinate: Coordinate) async -> String? { address }
}

final class PlaceNameShortenerTests: XCTestCase {

    func test_제한_이하면_그대로() {
        XCTAssertEqual(PlaceNameShortener.shorten("넘버즈인 베이커리", maxLength: 30), "넘버즈인 베이커리")
    }

    func test_지점_설명이_붙으면_앞부분만_쓴다() {
        XCTAssertEqual(
            PlaceNameShortener.shorten("No-brand Burger - KyungheeUniversity", maxLength: 30),
            "No-brand Burger"
        )
    }

    func test_괄호_앞까지만_쓴다() {
        XCTAssertEqual(
            PlaceNameShortener.shorten("Really Long Coffee Roasters Company (Hoegi Branch)", maxLength: 30),
            "Really Long Coffee Roasters"
        )
    }

    func test_구분자가_없으면_단어_경계에서_자른다() {
        XCTAssertEqual(
            PlaceNameShortener.shorten("Seoul Hoegi Station Exit One Bakery Cafe", maxLength: 30),
            "Seoul Hoegi Station Exit One"
        )
    }

    func test_띄어쓰기도_없으면_제한_길이로_자른다() {
        let name = String(repeating: "가", count: 50)
        XCTAssertEqual(PlaceNameShortener.shorten(name, maxLength: 30).count, 30)
    }
}

final class RankedPlaceNamesTests: XCTestCase {

    func test_가까운_순으로_정렬하고_반경_밖은_뺀다() {
        let names = NearestPlacePicker.rankedPlaces(
            among: [
                PlaceCandidate(name: "C", coordinate: north(40)),
                PlaceCandidate(name: "A", coordinate: north(5)),
                PlaceCandidate(name: "먼 곳", coordinate: north(90)),
                PlaceCandidate(name: "B", coordinate: north(20)),
            ],
            around: origin, withinMeters: 50, limit: 5
        )
        XCTAssertEqual(names.map(\.name), ["A", "B", "C"])
    }

    func test_같은_이름은_하나로_묶는다() {
        let names = NearestPlacePicker.rankedPlaces(
            among: [
                PlaceCandidate(name: "카페", coordinate: north(5)),
                PlaceCandidate(name: "카페", coordinate: north(10)),
                PlaceCandidate(name: "빵집", coordinate: north(15)),
            ],
            around: origin, withinMeters: 50, limit: 5
        )
        XCTAssertEqual(names.map(\.name), ["카페", "빵집"])
    }

    func test_도로명_주소를_후보에_유지한다() {
        let places = NearestPlacePicker.rankedPlaces(
            among: [PlaceCandidate(name: "카페", coordinate: north(5), address: "회기로 144")],
            around: origin, withinMeters: 50, limit: 5
        )
        XCTAssertEqual(places.first?.address, "회기로 144")
    }

    func test_개수_제한을_지킨다() {
        let candidates = (1...8).map { PlaceCandidate(name: "가게\($0)", coordinate: north(Double($0))) }
        let names = NearestPlacePicker.rankedPlaces(among: candidates, around: origin, withinMeters: 50, limit: 3)
        XCTAssertEqual(names.map(\.name), ["가게1", "가게2", "가게3"])
    }
}

final class KoreanAddressFormatterTests: XCTestCase {

    func test_시도_시군구_도로_번호를_한_줄로_합친다() {
        XCTAssertEqual(
            KoreanAddressFormatter.format(province: "경기도", city: "수원시", road: "만석로", number: "161"),
            "경기 수원시 만석로 161"
        )
    }

    func test_특별시는_줄여_쓴다() {
        XCTAssertEqual(
            KoreanAddressFormatter.format(province: "서울특별시", city: "동대문구", road: "회기로", number: "144"),
            "서울 동대문구 회기로 144"
        )
    }

    func test_번호가_없으면_도로까지만() {
        XCTAssertEqual(
            KoreanAddressFormatter.format(province: "서울특별시", city: "동대문구", road: "회기로", number: nil),
            "서울 동대문구 회기로"
        )
    }

    func test_앞_조각과_같은_조각은_한_번만() {
        XCTAssertEqual(
            KoreanAddressFormatter.format(province: "서울특별시", city: "서울", road: "회기로", number: "144"),
            "서울 회기로 144"
        )
    }

    func test_시군구에_시도_이름이_그대로_와도_한_번만_쓴다() {
        XCTAssertEqual(
            KoreanAddressFormatter.format(province: "서울특별시", city: "서울특별시", road: "회기로", number: "144"),
            "서울 회기로 144"
        )
    }

    func test_구가_있으면_시군구_뒤에_붙인다() {
        XCTAssertEqual(
            KoreanAddressFormatter.format(province: "서울특별시", city: "서울특별시", district: "동대문구", road: "회기로", number: "144"),
            "서울 동대문구 회기로 144"
        )
    }

    func test_도로가_없으면_장소_이름이_주소꼴일_때_그것을_쓴다() {
        let part = KoreanAddressFormatter.roadPart(thoroughfare: nil, subThoroughfare: "3-4", name: "회기로 144", subLocality: "회기동")
        XCTAssertEqual(part.road, "회기로 144")
        XCTAssertNil(part.number)
    }

    func test_도로도_주소꼴_이름도_없으면_동과_지번() {
        let part = KoreanAddressFormatter.roadPart(thoroughfare: nil, subThoroughfare: "3-4", name: "회기동", subLocality: "회기동")
        XCTAssertEqual(part.road, "회기동")
        XCTAssertEqual(part.number, "3-4")
    }

    func test_도로가_있으면_도로와_번호를_쓴다() {
        let part = KoreanAddressFormatter.roadPart(thoroughfare: "회기로", subThoroughfare: "144", name: "다른 이름 1", subLocality: "회기동")
        XCTAssertEqual(part.road, "회기로")
        XCTAssertEqual(part.number, "144")
    }

    func test_도로_정보가_없으면_nil() {
        XCTAssertNil(KoreanAddressFormatter.format(province: "서울특별시", city: nil, road: nil, number: nil))
    }
}

@MainActor
final class NoteMapLoadOnceTests: XCTestCase {

    func test_화면이_다시_나타나도_위치를_한_번만_잰다() async {
        let location = SuggestFakeLocation()
        let vm = NoteMapViewModel(location: location, permissionPromptTimeout: 0)
        await vm.loadIfNeeded()
        await vm.loadIfNeeded()
        XCTAssertEqual(location.sampleRequestCount, 1)
    }
}

@MainActor
final class NoteMapRefreshStateTests: XCTestCase {

    private final class SlowLocation: LocationProviding {
        var permission: LocationPermission = .granted
        var lastSample: LocationSample?
        var sample: LocationSample?
        var gate: CheckedContinuation<Void, Never>?
        func requestWhenInUse() {}
        func requestFreshSample() async -> LocationSample? {
            if sample == nil { return LocationSample(latitude: origin.latitude, longitude: origin.longitude, horizontalAccuracy: 5, timestamp: Date()) }
            await withCheckedContinuation { gate = $0 }
            return sample
        }
    }

    func test_새로고침_중에도_직전_위치로_캡슐_상태를_판정한다() async {
        let location = SlowLocation()
        let vm = NoteMapViewModel(location: location, permissionPromptTimeout: 0)
        await vm.refreshLocation()
        let note = Note(placeName: "근처", content: "", latitude: origin.latitude, longitude: origin.longitude,
                        unlockDate: Date().addingTimeInterval(-86_400))
        let before = vm.state(for: note)
        XCTAssertTrue(before.isAccessible)

        location.sample = LocationSample(latitude: origin.latitude, longitude: origin.longitude, horizontalAccuracy: 5, timestamp: Date())
        let refresh = Task { await vm.refreshLocation() }
        while location.gate == nil { await Task.yield() }

        XCTAssertEqual(vm.locationStatus, .measuring)
        XCTAssertEqual(vm.state(for: note), before)

        location.gate?.resume()
        await refresh.value
    }
}

@MainActor
final class NoteMapUnlockHintTests: XCTestCase {

    private func measuredVM() async -> NoteMapViewModel {
        let vm = NoteMapViewModel(location: SuggestFakeLocation(), permissionPromptTimeout: 0)
        await vm.refreshLocation()
        return vm
    }

    private func note(daysFromNow: Double, metersNorth: Double) -> Note {
        let place = north(metersNorth)
        return Note(placeName: "테스트", content: "", latitude: place.latitude, longitude: place.longitude,
                    unlockDate: Date().addingTimeInterval(86_400 * daysFromNow))
    }

    func test_날짜가_안_됐으면_날짜_안내() async {
        let vm = await measuredVM()
        XCTAssertEqual(vm.unlockHint(for: note(daysFromNow: 3, metersNorth: 0)), "열람 가능한 날짜가 아직 안 됐어요")
    }

    func test_멀리_있으면_가까이_가라는_안내() async {
        let vm = await measuredVM()
        let radius = Int(GeofencePolicy.provisional.unlockRadiusMeters)
        XCTAssertEqual(vm.unlockHint(for: note(daysFromNow: -1, metersNorth: 500)), "\(radius)m 이내로 가까이 가면 열 수 있어요")
    }

    func test_열_수_있으면_안내가_없다() async {
        let vm = await measuredVM()
        XCTAssertNil(vm.unlockHint(for: note(daysFromNow: -1, metersNorth: 5)))
    }
}

final class AddressFormatterTests: XCTestCase {

    func test_한글_도로는_한국식_순서() {
        XCTAssertEqual(
            AddressFormatter.line(province: "서울특별시", city: "서울특별시", district: nil, road: "회기로", number: "144"),
            "서울 회기로 144"
        )
    }

    func test_영문_도로는_영문식_순서() {
        XCTAssertEqual(
            AddressFormatter.line(province: "Seoul", city: "Dongdaemun-gu", district: nil, road: "Hoegi-ro", number: "144"),
            "144 Hoegi-ro, Dongdaemun-gu, Seoul"
        )
    }

    func test_영문에서_같은_조각은_한_번만() {
        XCTAssertEqual(
            AddressFormatter.line(province: "Seoul", city: "Seoul", district: nil, road: "Hoegi-ro", number: "144"),
            "144 Hoegi-ro, Seoul"
        )
    }

    func test_도로가_없으면_nil() {
        XCTAssertNil(AddressFormatter.line(province: "Seoul", city: nil, district: nil, road: nil, number: nil))
    }
}
