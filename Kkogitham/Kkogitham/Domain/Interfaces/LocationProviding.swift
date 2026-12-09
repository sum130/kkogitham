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

