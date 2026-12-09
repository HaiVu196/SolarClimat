//
//  FireDetection.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation
import CoreLocation

struct FireDetection: Identifiable, Codable, Hashable, Sendable {

    var id = UUID()

    let latitude: Double

    let longitude: Double

    let acquisitionDate: Date

    let acquisitionTime: String

    let satellite: String

    let confidence: String

    let frp: Double?

    let dayNight: String

    let source: FireSource

    var coordinate: CLLocationCoordinate2D {

        CLLocationCoordinate2D(
            latitude: latitude,
            longitude: longitude
        )
    }

    var confidenceLabel: String {

        switch confidence.lowercased() {

        case "l":
            return "Faible"

        case "n":
            return "Nominale"

        case "h":
            return "Élevée"

        default:
            return confidence
        }
    }
}
