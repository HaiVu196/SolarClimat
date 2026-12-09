//
//  BoundingBoxCalculator.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation

struct BoundingBoxCalculator {

    // Rayon moyen de la Terre en kilomètres

    private static let earthRadius = 6371.0

    enum CalculationError: LocalizedError {

        case invalidCoordinates

        case invalidRadius

        var errorDescription: String? {

            switch self {

            case .invalidCoordinates:
                return "Les coordonnées GPS sont invalides."

            case .invalidRadius:
                return "La distance de recherche est invalide."
            }
        }
    }

    static func calculate(
        latitude: Double,
        longitude: Double,
        radiusKm: Double
    ) throws -> [BoundingBox] {

        // 1. Vérification des coordonnées

        guard latitude.isFinite,

              longitude.isFinite,

              (-90...90).contains(latitude),

              (-180...180).contains(longitude) else {

            throw CalculationError.invalidCoordinates
        }

        guard radiusKm.isFinite,

              radiusKm > 0,

              radiusKm <= 500 else {

            throw CalculationError.invalidRadius
        }

        // 2. Conversion en radians

        let latitudeRad = latitude * .pi / 180

        let angularDistance = radiusKm / earthRadius

        let deltaLatitude = angularDistance * 180 / .pi

        let south = max(-90, latitude - deltaLatitude)

        let north = min(90, latitude + deltaLatitude)

        // 3. Cas des régions polaires

        if south <= -90 || north >= 90 {

            return [

                BoundingBox(
                    west: -180,
                    south: south,
                    east: 180,
                    north: north
                )
            ]
        }

        // 4. Correction de la longitude

        let ratio = sin(angularDistance)
            / cos(latitudeRad)

        let deltaLongitude =
            asin(min(1, max(-1, ratio)))
            * 180 / .pi

        let west = longitude - deltaLongitude

        let east = longitude + deltaLongitude

        // 5. Franchissement de l'antiméridien

        if west < -180 {

            return [

                BoundingBox(
                    west: west + 360,
                    south: south,
                    east: 180,
                    north: north
                ),

                BoundingBox(
                    west: -180,
                    south: south,
                    east: east,
                    north: north
                )
            ]
        }

        if east > 180 {

            return [

                BoundingBox(
                    west: west,
                    south: south,
                    east: 180,
                    north: north
                ),

                BoundingBox(
                    west: -180,
                    south: south,
                    east: east - 360,
                    north: north
                )
            ]
        }

        // 6. Cas normal

        return [

            BoundingBox(
                west: west,
                south: south,
                east: east,
                north: north
            )
        ]
    }
}
