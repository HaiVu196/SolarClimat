//
//  SolarCache.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation

@MainActor
final class SolarCache {

    private let defaults: UserDefaults

    private let storageKey = "solarCache.v1"

    private let maximumEntries = 10

    private let expiration: TimeInterval = 30 * 24 * 60 * 60

    private struct Entry: Codable {

        let key: String
        let resource: SolarResource
        let savedAt: Date
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    private func cacheKey(for place: Place) -> String {

        "\(place.latitude)_\(place.longitude)"
    }

    // MARK: - Lecture

    func load(for place: Place) -> SolarResource? {

        let key = cacheKey(for: place)

        return readEntries().first {

            $0.key == key

            && Date().timeIntervalSince($0.savedAt) < expiration

        }?.resource
    }

    // MARK: - Enregistrement

    func save(
        _ resource: SolarResource,
        for place: Place
    ) {

        let key = cacheKey(for: place)

        var entries = readEntries()

        entries.removeAll {

            $0.key == key

            || Date().timeIntervalSince($0.savedAt) >= expiration
        }

        entries.insert(

            Entry(
                key: key,
                resource: resource,
                savedAt: Date()
            ),

            at: 0
        )

        entries = Array(
            entries.prefix(maximumEntries)
        )

        if let data = try? JSONEncoder().encode(entries) {

            defaults.set(
                data,
                forKey: storageKey
            )
        }
    }

    private func readEntries() -> [Entry] {

        guard let data = defaults.data(
            forKey: storageKey
        ) else {
            return []
        }

        return (
            try? JSONDecoder().decode(
                [Entry].self,
                from: data
            )
        ) ?? []
    }
}
