//
//  Place.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//


import Foundation

struct Place: Codable, Identifiable, Hashable {
    let id: UUID
    let name: String
    let displayName: String
    let latitude: Double
    let longitude: Double

    init(
        id: UUID = UUID(),
        name: String,
        displayName: String,
        latitude: Double,
        longitude: Double
    ) {
        self.id = id
        self.name = name
        self.displayName = displayName
        self.latitude = latitude
        self.longitude = longitude
    }
}
