//
//  BoundingBox.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//

import Foundation

struct BoundingBox: Codable, Hashable, Sendable{

    let west: Double
    let south: Double
    let east: Double
    let north: Double

    var apiValue: String {

        [west, south, east, north]
            .map { String($0) }
            .joined(separator: ",")
    }
}
