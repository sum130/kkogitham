//
//  RegionNameResolving.swift
//  Kkogitham
//

import Foundation

@MainActor
protocol RegionNameResolving: AnyObject {
    func regionName(at coordinate: Coordinate) async -> String?
    func addressLine(at coordinate: Coordinate) async -> String?
}
