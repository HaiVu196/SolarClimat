//
//  PVGISSettings.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//

import Foundation

enum RoofOrientation: Int, CaseIterable, Codable, Hashable {

    case north = 180
    case northEast = -135
    case east = -90
    case southEast = -45
    case south = 0
    case southWest = 45
    case west = 90
    case northWest = 135

    var title: String {

        switch self {

        case .north:
            return "Nord"

        case .northEast:
            return "Nord-Est"

        case .east:
            return "Est"

        case .southEast:
            return "Sud-Est"

        case .south:
            return "Sud"

        case .southWest:
            return "Sud-Ouest"

        case .west:
            return "Ouest"

        case .northWest:
            return "Nord-Ouest"
        }
    }
}

struct PVGISSettings: Codable, Hashable {

    var inclination: Double = 30

    var orientation: RoofOrientation = .south

    var systemLoss: Double = 14
}
