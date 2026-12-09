//
//  ClimateViewModel.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation
import Observation

@MainActor
@Observable
final class ClimateViewModel {

    private(set) var state: LoadState<ClimateResult> = .loading

    private(set) var isFromCache = false

    private let service: NASAPowerService

    private let cache: ClimateCache

    init(
        service: NASAPowerService? = nil,
        cache: ClimateCache? = nil
    ) {

        self.service = service ?? NASAPowerService()

        self.cache = cache ?? ClimateCache()
    }

    // MARK: - Chargement

    func load(for place: Place) async {

        guard !Task.isCancelled else {
            return
        }

        state = .loading

        isFromCache = false

        let endYear = Calendar(identifier: .gregorian)
            .component(.year, from: Date()) - 1

        do {

            // 1. Vérifier le cache

            if let cached = cache.load(
                for: place,
                endYear: endYear
            ),
            let result = try? ClimateCalculator.calculate(
                cached
            ),
            result.firstPeriod.lowerBound == 1981,
            result.lastPeriod.upperBound == endYear {

                isFromCache = true

                state = .loaded(result)

                return
            }

            // 2. Appeler NASA POWER

            let temperatures =
                try await service.fetchAnnualTemperatures(
                    for: place,
                    startYear: 1981,
                    endYear: endYear
                )

            try Task.checkCancellation()

            // 3. Calculer le réchauffement

            let result = try ClimateCalculator.calculate(
                temperatures
            )

            // 4. Enregistrer dans le cache

            cache.save(
                temperatures,
                for: place,
                endYear: endYear
            )

            // 5. Mettre à jour l'interface

            state = .loaded(result)

        } catch is CancellationError {

            return

        } catch {

            guard !Task.isCancelled else {
                return
            }

            state = .failed(
                error.localizedDescription
            )
        }
    }

    // MARK: - Résumé

    func summary(for result: ClimateResult) -> String {

        let delta = result.warming

        let value = String(
            format: "%.2f",
            locale: Locale(identifier: "fr_FR"),
            abs(delta)
        )

        let first = """
        \(result.firstPeriod.lowerBound)–\(result.firstPeriod.upperBound)
        """

        let last = """
        \(result.lastPeriod.lowerBound)–\(result.lastPeriod.upperBound)
        """

        if delta >= 0.005 {

            return """
            La température moyenne a augmenté de \(value) °C entre les périodes \(first) et \(last).
            """

        } else if delta <= -0.005 {

            return """
            La température moyenne a diminué de \(value) °C entre les périodes \(first) et \(last).
            """

        } else {

            return """
            La température moyenne est restée globalement stable entre les périodes \(first) et \(last).
            """
        }
    }
}
