//
//  LocationProviding.swift
//  Kkogitham
//
//  Created by sumin Kong on 12/9/26.
//

import Foundation

@MainActor
protocol LocationProviding: AnyObject {
    var permission: LocationPermission { get }
    var lastSample: LocationSample? { get }
    
    func requestWhenInUse()
    func requestFreshSample() async -> LocationSample?
}

extension LocationProviding {
    func ensureWhenInUsePermission(timeout: TimeInterval) async -> Bool {
        if permission == .notDetermined {
            requestWhenInUse()
            let deadline = Date().addingTimeInterval(timeout)
            while permission == .notDetermined && Date() < deadline {
                try? await Task.sleep(nanoseconds: 200_000_000)
            }
        }
        return permission == .granted
    }
}
