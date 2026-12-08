//
//  GeofenceDebugView.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/8/26.
//

#if DEBUG
import SwiftUI
import SwiftData
import UIKit

struct GeofenceDebugView: View {
    @ObservedObject private var location = LocationService.shared
    @Query private var notes: [Note]
    @Environment(\.openURL) private var openURL
    @State private var radius: Double = 100
    
    var body: some View {
        NavigationStack {
            List {
                Section("권한") {
                    LabeledContent("위치 권한", value: location.authorization.debugText)
                    LabeledContent("위치 정확도",
                                   value: location.accuracyAuthorization == .fullAccuracy ? "정확한 위치" : "대략적 위치 (끄면 안 됨)")
                    Button("사용 중 허용 요청") { location.requestWhenInUse() }
                    Button("항상 허용 요청") { location.requestAlways() }
                    Button("알림 권한 요청") { location.requestNotificationPermission() }
                    Button("설정 앱 열기") {
                        if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                    }
                }
                
                Section("현재 위치") {
                    if let s = location.lastSample {
                        LabeledContent("위도/경도", value: String(format: "%.5f, %.5f", s.latitude, s.longitude))
                        LabeledContent("정확도", value: "±\(Int(s.horizontalAccuracy))m")
                        LabeledContent("시각", value: s.timestamp.formatted(date: .omitted, time: .standard))
                    } else {
                        Text("위치 없음").foregroundStyle(.secondary)
                    }
                    Button("위치 업데이트 시작") { location.startUpdates() }
                    Button("위치 업데이트 중지") { location.stopUpdates() }
                }
                
                Section("지오펜스 등록") {
                    Picker("반경", selection: $radius) {
                        ForEach([50.0, 100, 150, 200], id: \.self) { Text("\(Int($0))m").tag($0) }
                    }
                    .pickerStyle(.segmented)
                    Button("현재 위치에 테스트 영역 등록") { location.registerTestRegion(radius: radius) }
                    Button("저장된 쪽지 기준 동기화 (가까운 18개)") {
                        let targets = notes.filter { !$0.isUnlocked }.map {
                            GeofenceTarget(id: $0.id.uuidString, latitude: $0.latitude,
                                           longitude: $0.longitude, radiusMeters: radius)
                        }
                        location.sync(with: targets)
                    }
                    Button("전체 해제", role: .destructive) { location.stopAll() }
                }
                
                Section("등록된 영역 (\(location.monitored.count))") {
                    ForEach(location.monitored) { t in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(t.id.prefix(18)).font(.caption.monospaced())
                            Text(detail(for: t)).font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                
                Section("로그") {
                    ShareLink(item: location.logFileURL) {
                        Label("로그 내보내기", systemImage: "square.and.arrow.up")
                    }
                    Button("로그 지우기", role: .destructive) { location.clearLog() }
                    ForEach(Array(location.logLines.reversed().enumerated()), id: \.offset) { _, line in
                        Text(line).font(.caption.monospaced())
                    }
                }
            }
            .navigationTitle("지오펜스 실측")
            .onAppear { location.startUpdates() }
        }
    }
    
    private func detail(for t: GeofenceTarget) -> String {
        var text = "반경 \(Int(t.radiusMeters))m"
        if let s = location.lastSample {
            let d = GeoMath.distanceMeters(from: s.coordinate, to: t.coordinate)
            text += " · 중심까지 \(Int(d))m"
        }
        return text
    }
}

#endif
