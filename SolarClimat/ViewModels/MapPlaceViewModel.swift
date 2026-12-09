//
//  MapPlaceViewModel.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation
import Observation

@MainActor
@Observable
final class MapPlaceViewModel {

    private let service = ReverseGeocodingService()

    func resolvePlace(
        _ place: Place
    ) async throws -> Place {

        try Task.checkCancellation()

        // Conserver les lieux déjà identifiés

        guard place.displayName == "Position sur la carte"
                || place.name == "Point sélectionné" else {

            return place
        }

        do {

            let suggestion = try await service.suggestion(
                for: place
            )

            try Task.checkCancellation()

            guard let suggestion else {
                return place
            }

            return Place(

                id: place.id,

                name: suggestion.name,

                displayName: suggestion.address,

                latitude: place.latitude,

                longitude: place.longitude
            )

        } catch {

            try Task.checkCancellation()

            // Conserver les coordonnées si le
            // géocodage inverse échoue.

            return place
        }
    }
}
