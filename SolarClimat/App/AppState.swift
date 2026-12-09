//
//  AppState.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//


import Foundation
import Observation

@MainActor
@Observable
final class AppState {
    var selectedPlace: Place?
    var solarInstallation = SolarInstallation()
    var profitabilitySettings = ProfitabilitySettings()
    let comparisonViewModel = ComparisonViewModel()
    private(set) var favorites: [Place] = []
    private(set) var recentPlaces: [Place] = []
    private let recentPlacesKey = "recentPlaces"
    private let favoritesKey = "favoritePlaces"

    init() {
        loadFavorites()
        loadRecentPlaces()
    }

    func selectPlace(_ place: Place) {
        selectedPlace = place
    }

    func clearPlace() {
        selectedPlace = nil
    }
    
    // MARK: - Recherches récentes

    func addRecentPlace(_ place: Place) {

        recentPlaces.removeAll {
            isSamePlace($0, place)
        }

        recentPlaces.insert(place, at: 0)

        recentPlaces = Array(
            recentPlaces.prefix(3)
        )

        saveRecentPlaces()
    }

    func clearRecentPlaces() {

        recentPlaces.removeAll()

        saveRecentPlaces()
    }

    private func saveRecentPlaces() {

        if let data = try? JSONEncoder().encode(recentPlaces) {

            UserDefaults.standard.set(
                data,
                forKey: recentPlacesKey
            )
        }
    }

    private func loadRecentPlaces() {

        guard let data = UserDefaults.standard.data(
            forKey: recentPlacesKey
        ) else {
            return
        }

        let places = (
            try? JSONDecoder().decode(
                [Place].self,
                from: data
            )
        ) ?? []

        recentPlaces = Array(places.prefix(3))
    }

    // MARK: - Favorites

    func isFavorite(_ place: Place) -> Bool {
        favorites.contains {
            isSamePlace($0, place)
        }
    }

    func addFavorite(_ place: Place) {
        guard !isFavorite(place) else { return }

        favorites.append(place)
        saveFavorites()
    }

    func removeFavorite(_ place: Place) {
        favorites.removeAll {
            isSamePlace($0, place)
        }

        saveFavorites()
    }
    
    
    func saveNamedFavorite(
        _ place: Place,
        name: String,
        displayName: String
    ) {

        let cleanedName = name.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !cleanedName.isEmpty else { return }

        let existingIndex = favorites.firstIndex {
            isSamePlace($0, place)
        }

        let updatedPlace = Place(
            id: existingIndex.map { favorites[$0].id } ?? place.id,
            name: cleanedName,
            displayName: displayName,
            latitude: place.latitude,
            longitude: place.longitude
        )

        if let existingIndex {

            favorites[existingIndex] = updatedPlace

        } else {

            favorites.append(updatedPlace)
        }

        if let selectedPlace,
           isSamePlace(selectedPlace, place) {

            self.selectedPlace = updatedPlace
        }

        saveFavorites()
    }


    func toggleFavorite(_ place: Place) {
        if isFavorite(place) {
            removeFavorite(place)
        } else {
            addFavorite(place)
        }
    }

    private func isSamePlace(
        _ first: Place,
        _ second: Place
    ) -> Bool {
        abs(first.latitude - second.latitude) < 0.00001
        && abs(first.longitude - second.longitude) < 0.00001
    }

    // MARK: - Persistence

    private func saveFavorites() {
        if let data = try? JSONEncoder().encode(favorites) {
            UserDefaults.standard.set(
                data,
                forKey: favoritesKey
            )
        }
    }

    private func loadFavorites() {
        guard let data = UserDefaults.standard.data(
            forKey: favoritesKey
        ) else {
            return
        }

        favorites = (
            try? JSONDecoder().decode(
                [Place].self,
                from: data
            )
        ) ?? []
    }
    
}
