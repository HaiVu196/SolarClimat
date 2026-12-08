//
//  ReverseGeocodingService.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//


import Foundation
import CoreLocation

@MainActor
final class ReverseGeocodingService {

    func suggestion(
        for place: Place
    ) async throws -> (name: String, address: String)? {

        let location = CLLocation(
            latitude: place.latitude,
            longitude: place.longitude
        )

        let geocoder = CLGeocoder()

        let placemarks = try await geocoder.reverseGeocodeLocation(
            location,
            preferredLocale: Locale(identifier: "fr_FR")
        )

        guard let placemark = placemarks.first else {
            return nil
        }

        guard let name = placemark.locality
                ?? placemark.subLocality
                ?? placemark.name
                ?? placemark.administrativeArea
        else {
            return nil
        }

        let address = [
            Optional(name),
            placemark.administrativeArea,
            placemark.country
        ]
        .compactMap { $0 }
        .joined(separator: ", ")

        return (name, address)
    }
}
