//
//  FavoriteNameViewModel.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//


import Foundation
import Observation

@MainActor
@Observable
final class FavoriteNameViewModel {

    let place: Place

    var name: String

    private(set) var suggestedName: String?
    private(set) var displayName: String
    private(set) var isLoading = false
    private(set) var suggestionFailed = false

    private let initialName: String
    private let service = ReverseGeocodingService()

    init(place: Place) {

        self.place = place
        self.displayName = place.displayName

        let defaultName: String

        if place.name == "Point sélectionné" {

            defaultName = String(
                format: "Point %.4f, %.4f",
                place.latitude,
                place.longitude
            )

        } else {

            defaultName = place.name
        }

        self.name = defaultName
        self.initialName = defaultName
    }

    var cleanedName: String {
        name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )
    }

    func loadSuggestion() async {

        guard !isLoading else { return }

        // Pas de requête si le lieu possède déjà une adresse.
        guard place.displayName == "Position sur la carte"
        else {
            return
        }

        isLoading = true
        suggestionFailed = false

        defer {
            isLoading = false
        }

        do {

            guard let suggestion = try await service.suggestion(
                for: place
            ) else {
                suggestionFailed = true
                return
            }

            guard !Task.isCancelled else { return }

            suggestedName = suggestion.name
            displayName = suggestion.address

            // Ne pas écraser le texte saisi par l'utilisateur.
            if name == initialName,
               place.name == "Point sélectionné" {

                name = suggestion.name
            }

        } catch {

            if !Task.isCancelled {
                suggestionFailed = true
            }
        }
    }

    func useSuggestion() {

        if let suggestedName {
            name = suggestedName
        }
    }
}
