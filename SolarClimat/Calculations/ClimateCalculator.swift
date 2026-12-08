//
//  ClimateCalculator.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//


import Foundation

struct ClimateCalculator {

    // MARK: - Erreurs

    enum CalculationError: LocalizedError {

        case insufficientData
        case invalidData

        var errorDescription: String? {

            switch self {

            case .insufficientData:
                return "Au moins 20 années de données sont nécessaires."

            case .invalidData:
                return "Les données climatiques sont incomplètes ou invalides."
            }
        }
    }

    // MARK: - Moyenne

    static func average(
        _ values: [Double]
    ) -> Double? {

        guard !values.isEmpty,
              values.allSatisfy({ $0.isFinite }) else {
            return nil
        }

        return values.reduce(0, +)
            / Double(values.count)
    }

    // MARK: - Réchauffement climatique

    static func calculate(
        _ temperatures: [YearTemperature]
    ) throws -> ClimateResult {

        guard temperatures.count >= 20 else {
            throw CalculationError.insufficientData
        }

        // 1. Trier les données par année

        let sorted = temperatures.sorted {
            $0.year < $1.year
        }

        // 2. Vérifier les données

        guard sorted.allSatisfy({
            $0.temperature.isFinite
        }) else {
            throw CalculationError.invalidData
        }

        let consecutiveYears = zip(
            sorted,
            sorted.dropFirst()
        ).allSatisfy { pair in

            pair.1.year == pair.0.year + 1
        }

        guard consecutiveYears else {
            throw CalculationError.invalidData
        }

        // 3. Sélectionner les deux périodes

        let firstTenYears = Array(sorted.prefix(10))

        let lastTenYears = Array(sorted.suffix(10))

        // 4. Calculer les moyennes

        guard let firstAverage = average(
            firstTenYears.map(\.temperature)
        ),
        let lastAverage = average(
            lastTenYears.map(\.temperature)
        ),
        let firstStart = firstTenYears.first?.year,
        let firstEnd = firstTenYears.last?.year,
        let lastStart = lastTenYears.first?.year,
        let lastEnd = lastTenYears.last?.year else {

            throw CalculationError.invalidData
        }

        // 5. Retourner le résultat

        return ClimateResult(

            temperatures: sorted,

            firstPeriod: firstStart...firstEnd,

            lastPeriod: lastStart...lastEnd,

            firstPeriodAverage: firstAverage,

            lastPeriodAverage: lastAverage
        )
    }
}
