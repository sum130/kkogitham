//
//  LocationService.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/8/26.
//

import Foundation
import Combine
import CoreLocation
import UserNotifications

@MainActor
final class LocationService: NSObject, ObservableObject {
    static let shared = LocationService()

    @Published private(set) var authorization: CLAuthorizationStatus = .notDetermined
    @Published private(set) var accuracyAuthorization: CLAccuracyAuthorization = .fullAccuracy
    @Published private(set) var lastSample: LocationSample?
    @Published private(set) var monitored: [GeofenceTarget] = []
    @Published private(set) var logLines: [String] = []

    var permission: LocationPermission { authorization.asPermission }
    /// 캡슐을 남긴 장소에 들어왔을 때 호출한다. 앱을 조립할 때 연결한다.
    var onPlaceEntered: ((Coordinate) -> Void)?
    /// 영역 목록을 다시 만들어야 할 때(큰 이동, 권한 변경) 호출한다.
    var onRefreshNeeded: (() -> Void)?

    let logFileURL: URL
    private let manager = CLLocationManager()

    // 위치 업데이트 상태 (실측 화면의 연속 업데이트 vs 열어보기용 임시 업데이트)
    private var isUpdating = false
    private var startedTemporarily = false

    // 지오펜스 이벤트 처리
    private var pendingFreshCheck: Set<String> = []
    private var lastEventAt: [String: Date] = [:]

    // 열어보기용 새 위치 요청
    private struct FreshRequest {
        let continuation: CheckedContinuation<LocationSample?, Never>
        var best: LocationSample?
    }
    private var freshRequests: [UUID: FreshRequest] = [:]
    private let freshSampleMaxAge: TimeInterval = 10

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MM-dd HH:mm:ss"
        return f
    }()

    override init() {
        logFileURL = FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("geofence_log.txt")
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
        authorization = manager.authorizationStatus
        accuracyAuthorization = manager.accuracyAuthorization
        // 재실행 시 시스템에 남아 있는 등록 영역 복원
        monitored = manager.monitoredRegions.compactMap {
            ($0 as? CLCircularRegion).map(Self.target(from:))
        }
        loadLog()
        startSignificantChangesIfPossible()
        log("앱 시작 (등록된 영역 \(monitored.count)개)")
    }

    // MARK: 권한

    func requestWhenInUse() { manager.requestWhenInUseAuthorization() }
    func requestAlways() { manager.requestAlwaysAuthorization() }

    func requestNotificationPermission() {
        Task {
            let granted = (try? await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound])) ?? false
            log("알림 권한: \(granted ? "허용" : "거부")")
        }
    }

    // MARK: 위치 업데이트 (실측 화면용, 포그라운드 전용)

    func startUpdates() {
        guard permission == .granted else { return }
        isUpdating = true
        startedTemporarily = false   // 연속 업데이트가 우선이므로 임시 중지 대상에서 제외
        manager.startUpdatingLocation()
    }

    func stopUpdates() {
        isUpdating = false
        manager.stopUpdatingLocation()
    }

    // MARK: 새 위치 1회 요청 (열어보기용)

    /// 정확도 기준을 만족하는 새 샘플이 오면 즉시 반환하고, 시간 안에 못 얻으면 가장 정확했던 샘플(없으면 nil)을 반환한다.
    func requestFreshSample(timeout: TimeInterval) async -> LocationSample? {
        guard permission == .granted else { return nil }
        let id = UUID()
        log("위치 요청 시작 (최대 \(Int(timeout))초)")
        return await withCheckedContinuation { continuation in
            self.freshRequests[id] = FreshRequest(continuation: continuation, best: nil)
            self.beginTemporaryUpdates()
            Task { @MainActor [weak self] in
                try? await Task.sleep(nanoseconds: UInt64(timeout * 1_000_000_000))
                self?.finishFreshRequest(id)
            }
        }
    }

    func requestFreshSample() async -> LocationSample? {
        await requestFreshSample(timeout: 10)
    }

    private func beginTemporaryUpdates() {
        guard !isUpdating, !startedTemporarily else { return }
        manager.startUpdatingLocation()
        startedTemporarily = true
    }

    private func endTemporaryUpdates() {
        guard startedTemporarily else { return }
        manager.stopUpdatingLocation()
        startedTemporarily = false
    }

    private func finishFreshRequest(_ id: UUID, with sample: LocationSample? = nil) {
        guard let request = freshRequests.removeValue(forKey: id) else { return }
        let result = sample ?? request.best
        if let result {
            log("위치 요청 완료: 정확도 ±\(Int(result.horizontalAccuracy))m")
        } else {
            log("위치 요청 시간 초과 (샘플 없음)")
        }
        request.continuation.resume(returning: result)
        if freshRequests.isEmpty { endTemporaryUpdates() }
    }

    /// 모든 위치 샘플은 여기로 들어온다.
    private func ingest(_ sample: LocationSample) {
        lastSample = sample

        if !pendingFreshCheck.isEmpty {
            for id in pendingFreshCheck {
                if let t = monitored.first(where: { $0.id == id }) {
                    let d = GeoMath.distanceMeters(from: sample.coordinate, to: t.coordinate)
                    log("신규 위치 \(id.prefix(8)): 중심까지 \(Int(d))m, 정확도 ±\(Int(sample.horizontalAccuracy))m")
                }
            }
            pendingFreshCheck.removeAll()
        }

        guard !freshRequests.isEmpty else { return }
        let age = Date().timeIntervalSince(sample.timestamp)
        guard sample.horizontalAccuracy >= 0, age <= freshSampleMaxAge else { return }

        for id in Array(freshRequests.keys) {
            guard var request = freshRequests[id] else { continue }
            if request.best == nil || sample.horizontalAccuracy < (request.best?.horizontalAccuracy ?? .infinity) {
                request.best = sample
                freshRequests[id] = request
            }
            if sample.horizontalAccuracy <= GeofencePolicy.provisional.maxAccuracyMeters {
                finishFreshRequest(id, with: sample)
            }
        }
    }

    // MARK: 지오펜스

    func registerTestRegion(radius: Double) {
        guard let c = lastSample?.coordinate else {
            log("현재 위치가 없어 등록하지 못함")
            return
        }
        let id = "test-\(Int(radius))m-\(Int(Date().timeIntervalSince1970) % 100_000)"
        start(GeofenceTarget(id: id, latitude: c.latitude, longitude: c.longitude, radiusMeters: radius))
    }

    /// 가까운 limit개만 등록하고 나머지는 해제. 실측용 테스트 영역은 건드리지 않는다.
    func sync(with targets: [GeofenceTarget], limit: Int? = nil) {
        let limit = limit ?? GeofencePolicy.provisional.maxRegions
        guard let origin = lastSample?.coordinate else {
            log("현재 위치가 없어 동기화하지 못함")
            return
        }
        let desired = GeofenceSelector.nearest(targets, to: origin, limit: limit)
        let plan = GeofenceSelector.plan(current: monitored.filter { !$0.isTest }, desired: desired)
        plan.stop.forEach { stop(id: $0) }
        plan.start.forEach { start($0) }
        log("동기화: 후보 \(targets.count)개 → 등록 \(desired.count)개 (추가 \(plan.start.count), 해제 \(plan.stop.count))")
    }

    /// 캡슐 영역만 목록과 똑같이 맞춘다. 실측용 테스트 영역은 건드리지 않는다.
    func registerCapsuleRegions(_ targets: [GeofenceTarget]) {
        let plan = GeofenceSelector.plan(current: monitored.filter { !$0.isTest }, desired: targets)
        plan.stop.forEach { stop(id: $0) }
        plan.start.forEach { start($0) }
        log("캡슐 영역 갱신: 목표 \(targets.count)개 (추가 \(plan.start.count), 해제 \(plan.stop.count))")
    }

    /// 큰 이동(수백 m~수 km) 때 앱을 깨워 영역 목록을 갱신하기 위함. 백그라운드 깨움은 "항상 허용"일 때만 된다.
    private func startSignificantChangesIfPossible() {
        guard authorization == .authorizedAlways,
              CLLocationManager.significantLocationChangeMonitoringAvailable() else { return }
        manager.startMonitoringSignificantLocationChanges()
    }

    func stopAll() {
        monitored.map(\.id).forEach { stop(id: $0) }
        log("전체 해제")
    }

    private func start(_ t: GeofenceTarget) {
        guard CLLocationManager.isMonitoringAvailable(for: CLCircularRegion.self) else {
            log("이 기기는 지역 모니터링을 지원하지 않음")
            return
        }
        let radius = min(t.radiusMeters, manager.maximumRegionMonitoringDistance)
        let region = CLCircularRegion(
            center: CLLocationCoordinate2D(latitude: t.latitude, longitude: t.longitude),
            radius: radius,
            identifier: t.id
        )
        region.notifyOnEntry = true
        region.notifyOnExit = true
        manager.startMonitoring(for: region)
        manager.requestState(for: region)   // 등록 시점에 안/밖인지 로그로 확인
        monitored.removeAll { $0.id == t.id }
        monitored.append(t)
        log("등록 \(t.id.prefix(8)) 반경 \(Int(radius))m")
    }

    private func stop(id: String) {
        if let region = manager.monitoredRegions.first(where: { $0.identifier == id }) {
            manager.stopMonitoring(for: region)
        }
        monitored.removeAll { $0.id == id }
    }

    private func handle(_ label: String, regionID: String, center: Coordinate?, at date: Date) {
        // 종료 후 재실행 때 같은 이벤트가 연달아 오는 경우 무시
        let key = "\(label)-\(regionID)"
        if let prev = lastEventAt[key], date.timeIntervalSince(prev) < 5 {
            log("\(label) \(regionID.prefix(8)) (중복, 무시)", at: date)
            return
        }
        lastEventAt[key] = date

        var detail = ""
        if let s = lastSample, let t = monitored.first(where: { $0.id == regionID }) {
            let d = GeoMath.distanceMeters(from: s.coordinate, to: t.coordinate)
            let age = Int(date.timeIntervalSince(s.timestamp))
            detail = " (샘플 \(age)초 전 기준 중심까지 \(Int(d))m, 정확도 ±\(Int(s.horizontalAccuracy))m)"
        }
        log("\(label) \(regionID.prefix(8))\(detail)", at: date)

        #if DEBUG
        if regionID.hasPrefix("test-") {
            notify(title: "지오펜스 \(label)", body: String(regionID.prefix(8)))
        }
        #endif
        if label == "ENTER", !regionID.hasPrefix("test-"), let center {
            onPlaceEntered?(center)
        }

        // 이벤트 직후 새 위치로 거리를 한 번 더 기록 (연속 업데이트 중이면 다음 샘플을 사용)
        pendingFreshCheck.insert(regionID)
        if !isUpdating { manager.requestLocation() }
    }

    private func notify(title: String, body: String) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }

    private static func target(from region: CLCircularRegion) -> GeofenceTarget {
        GeofenceTarget(
            id: region.identifier,
            latitude: region.center.latitude,
            longitude: region.center.longitude,
            radiusMeters: region.radius
        )
    }

    // MARK: 로그 (파일에도 저장해서 앱이 종료돼도 남김)

    func clearLog() {
        logLines = []
        try? FileManager.default.removeItem(at: logFileURL)
    }

    private func log(_ message: String, at date: Date = Date()) {
        #if DEBUG
        let line = "\(Self.timeFormatter.string(from: date)) \(message)"
        logLines.append(line)
        if logLines.count > 500 { logLines.removeFirst(logLines.count - 500) }
        append(line + "\n")
        #endif
    }

    private func append(_ text: String) {
        guard let data = text.data(using: .utf8) else { return }
        if let handle = try? FileHandle(forWritingTo: logFileURL) {
            defer { try? handle.close() }
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: data)
        } else {
            try? data.write(to: logFileURL)
        }
    }

    private func loadLog() {
        guard let text = try? String(contentsOf: logFileURL, encoding: .utf8) else { return }
        logLines = Array(text.split(separator: "\n").suffix(300).map(String.init))
    }
}

// MARK: - LocationProviding

extension LocationService: LocationProviding {}
extension LocationService: GeofenceRegistering {}

// MARK: - CLLocationManagerDelegate (콜백은 값만 뽑아 MainActor로 넘긴다)

extension LocationService: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        let accuracy = manager.accuracyAuthorization
        Task { @MainActor in
            self.authorization = status
            self.accuracyAuthorization = accuracy
            let accuracyText: String
            if status.asPermission == .granted {
                accuracyText = accuracy == .fullAccuracy ? "정확" : "대략적(지오펜스 불안정)"
            } else {
                accuracyText = "-"
            }
            self.log("권한: \(status.debugText), 위치 정확도: \(accuracyText)")
            self.startSignificantChangesIfPossible()
            self.onRefreshNeeded?()
            
            #if DEBUG
            self.startUpdates()
            #endif
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        let lat = loc.coordinate.latitude
        let lon = loc.coordinate.longitude
        let acc = loc.horizontalAccuracy
        let ts = loc.timestamp
        Task { @MainActor in
            // 연속 업데이트나 열어보기 요청이 없는데 들어온 위치는 큰 이동 알림이다
            let isSignificantChange = !self.isUpdating && self.freshRequests.isEmpty
            self.ingest(LocationSample(latitude: lat, longitude: lon, horizontalAccuracy: acc, timestamp: ts))
            if isSignificantChange { self.onRefreshNeeded?() }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
        let id = region.identifier
        let now = Date()
        let center = (region as? CLCircularRegion).map {
            Coordinate(latitude: $0.center.latitude, longitude: $0.center.longitude)
        }
        Task { @MainActor in self.handle("ENTER", regionID: id, center: center, at: now) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {
        let id = region.identifier
        let now = Date()
        Task { @MainActor in self.handle("EXIT", regionID: id, center: nil, at: now) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didDetermineState state: CLRegionState, for region: CLRegion) {
        let id = region.identifier
        let now = Date()
        let text = state == .inside ? "현재 안쪽" : (state == .outside ? "현재 바깥쪽" : "알 수 없음")
        Task { @MainActor in self.log("상태 \(id.prefix(8)): \(text)", at: now) }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, monitoringDidFailFor region: CLRegion?, withError error: Error) {
        let id = region?.identifier ?? "-"
        let message = error.localizedDescription
        Task { @MainActor in self.log("모니터링 실패 \(id.prefix(8)): \(message)") }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        let isDenied = (error as? CLError)?.code == .denied
        let message = error.localizedDescription
        Task { @MainActor in
            if isDenied {
                self.log("위치 권한 없음 (업데이트 중지)")
                self.stopUpdates()
            } else {
                self.log("위치 오류: \(message)")
            }
        }
    }
}

extension CLAuthorizationStatus {
    var debugText: String {
        switch self {
        case .notDetermined: return "미결정"
        case .restricted: return "제한됨"
        case .denied: return "거부됨"
        case .authorizedAlways: return "항상 허용"
        case .authorizedWhenInUse: return "사용 중에만 허용"
        @unknown default: return "알 수 없음"
        }
    }

    var asPermission: LocationPermission {
        switch self {
        case .authorizedAlways, .authorizedWhenInUse: return .granted
        case .notDetermined: return .notDetermined
        default: return .denied
        }
    }
}
