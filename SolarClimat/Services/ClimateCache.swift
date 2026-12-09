//
//  ClimatCache`.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation

@MainActor
final class ClimateCache {

    private let defaults: UserDefaults

    private let storageKey = "climateCache.v1"

    private let maximumEntries = 10

    private struct Entry: Codable {

        let key: String

        let temperatures: [YearTemperature]
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    // MARK: - Clé du cache

    private func cacheKey(
        for place: Place,
        endYear: Int
    ) -> String {

        "\(place.latitude)_\(place.longitude)_1981_\(endYear)"
    }

    // MARK: - Lecture

    func load(
        for place: Place,
        endYear: Int
    ) -> [YearTemperature]? {

        let key = cacheKey(
            for: place,
            endYear: endYear
        )

        return readEntries()
            .first { $0.key == key }?
            .temperatures
    }

    // MARK: - Enregistrement

    func save(
        _ temperatures: [YearTemperature],
        for place: Place,
        endYear: Int
    ) {

        let key = cacheKey(
            for: place,
            endYear: endYear
        )

        var entries = readEntries()

        entries.removeAll {
            $0.key == key
        }

        entries.insert(
            Entry(
                key: key,
                temperatures: temperatures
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
