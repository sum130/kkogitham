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
    
    let logFileURL: URL
    private let manager = CLLocationManager()
    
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
        //재실행 시 시스템에 남아 있는 등록 영역 복원
        monitored = manager.monitoredRegions.compactMap {
            ($0 as? CLCircularRegion).map(Self.target(from:))
        }
        loadLog()
        log("앱 시작 (등록된 영역 \(monitored.count)개)")
    }
    
    
    //MARK: 권한
    
    func requestWhenInUse() { manager.requestWhenInUseAuthorization() }
    func requestAlways() { manager.requestAlwaysAuthorization() }
    
    func requestNotificationPermission() {
        Task {
            let granted = (try? await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound])) ?? false
            log("알림 권한: \(granted ? "허용" : "거부")")
        }
    }
    
    //MARK: 위치 업데이트 (실측 화면용, 포그라운드 전용)
    
    func startUpdates() {
        guard authorization == .authorizedWhenInUse || authorization == .authorizedAlways else { return }
        manager.startUpdatingLocation()
    }
    
    func stopUpdates() { manager.stopUpdatingLocation() }
    
    //MARK: - 지오펜스
    
    func registerTestRegion(radius: Double) {
        guard let c = lastSample?.coordinate else {
            log("현재 위치가 없어 등록하지 못함")
            return
        }
        let id = "test-\(Int(radius))m-\(Int(Date().timeIntervalSince1970) % 100_000)"
        start(GeofenceTarget(id: id, latitude: c.latitude, longitude: c.longitude, radiusMeters: radius))
    }
    
    /// 가까운 limit개만 등록하고 나머지는 해제 (테스트 영역도 목록에 없으면 해제됨)
    func sync(with targets: [GeofenceTarget], limit: Int = 18) {
        guard let origin = lastSample?.coordinate else {
            log("현재 위치가 없어 동기화하지 못함")
            return
        }
        let desired = GeofenceSelector.nearest(targets, to: origin, limit: limit)
        let plan = GeofenceSelector.plan(current: monitored, desired: desired)
        plan.stop.forEach { stop(id: $0) }
        plan.start.forEach { start($0) }
        log("동기화: 후보 \(targets.count)개 -> 등록 \(desired.count)개 (추가 \(plan.start.count), 해제 \(plan.stop.count))")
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
    
    private func handle(_ label: String, regionID: String, at date: Date) {
        var detail = ""
        if let s = lastSample, let t = monitored.first(where: { $0.id == regionID }) {
            let d = GeoMath.distanceMeters(from: s.coordinate, to: t.coordinate)
            detail = " (마지막 위치 기준 중심까지 \(Int(d))m, 정확도 ±\(Int(s.horizontalAccuracy))m)"
        }
        log("\(label) \(regionID.prefix(8))\(detail)", at: date)
        notify(title: "지오펜스 \(label)", body: String(regionID.prefix(8)))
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
        let line = "\(Self.timeFormatter.string(from: date)) \(message)"
        logLines.append(line)
        if logLines.count > 500 { logLines.removeFirst(logLines.count - 500) }
        append(line + "\n")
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

// MARK: - CLLocationManagerDelegate (콜백은 값만 뽑아 MainActor로 넘긴다)

extension LocationService: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        let accuracy = manager.accuracyAuthorization
        Task { @MainActor in
            self.authorization = status
            self.accuracyAuthorization = accuracy
            self.log("권한: \(status.debugText), 위치 정확도: \(accuracy == .fullAccuracy ? "정확" : "대략적(지오펜스 불안정)")")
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
            self.lastSample = LocationSample(latitude: lat, longitude: lon, horizontalAccuracy: acc, timestamp: ts)
        }
    }
    
    nonisolated func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
        let id = region.identifier
        let now = Date()
        Task { @MainActor in self.handle("ENTER", regionID: id, at: now) }
    }
    
    nonisolated func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {
        let id = region.identifier
        let now = Date()
        Task { @MainActor in self.handle("EXIT", regionID: id, at: now) }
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
        let message = error.localizedDescription
        Task { @MainActor in self.log("위치 오류: \(message)") }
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
}

extension CLAuthorizationStatus {
    var asPermission: LocationPermission {
        switch self {
        case .authorizedAlways, .authorizedWhenInUse: return .granted
        case .notDetermined: return .notDetermined
        default: return .denied
        }
    }
}
