//
//  SolarCalculator.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation

struct SolarCalculator {

    // Irradiance de référence STC : kW/m²

    private static let referenceIrradiance = 1.0

    // Année type de 365 jours

    private static let daysPerMonth = [

        31, 28, 31, 30, 31, 30,

        31, 31, 30, 31, 30, 31
    ]

    // MARK: - Erreurs

    enum CalculationError: LocalizedError {

        case invalidInstallation

        case invalidIrradiation

        var errorDescription: String? {

            switch self {

            case .invalidInstallation:
                return "Les paramètres de l’installation sont invalides."

            case .invalidIrradiation:
                return "Les données d’ensoleillement sont invalides ou incomplètes."
            }
        }
    }

    // MARK: - Puissance crête

    static func installedPower(
        for installation: SolarInstallation
    ) throws -> Double {

        switch installation.mode {

        case .surface:

            guard installation.surface.isFinite,
                  installation.surface > 0,
                  installation.efficiency.isFinite,
                  installation.efficiency > 0,
                  installation.efficiency <= 1 else {

                throw CalculationError.invalidInstallation
            }

            return installation.surface
                * installation.efficiency
                * referenceIrradiance

        case .power:

            guard installation.peakPower.isFinite,
                  installation.peakPower > 0 else {

                throw CalculationError.invalidInstallation
            }

            return installation.peakPower
        }
    }

    // MARK: - Production photovoltaïque

    static func calculate(

        irradiation: [MonthlyIrradiation],

        installation: SolarInstallation

    ) throws -> SolarResult {

        // 1. Vérifier le ratio de performance

        let pr = installation.performanceRatio

        guard pr.isFinite,
              pr > 0,
              pr <= 1 else {

            throw CalculationError.invalidInstallation
        }

        // 2. Calculer la puissance crête

        let power = try installedPower(
            for: installation
        )

        guard power.isFinite,
              power > 0 else {

            throw CalculationError.invalidInstallation
        }

        // 3. Trier et vérifier les données

        let sorted = irradiation.sorted {
            $0.month < $1.month
        }

        guard sorted.map(\.month) == Array(1...12),

              sorted.allSatisfy({

                  $0.dailyIrradiation.isFinite

                  && $0.dailyIrradiation >= 0

              }) else {

            throw CalculationError.invalidIrradiation
        }

        // 4. Calcul mensuel

        let productions = sorted.map { item in

            let days = daysPerMonth[item.month - 1]

            let monthlyIrradiation =
                item.dailyIrradiation * Double(days)

            let production =
                monthlyIrradiation
                / referenceIrradiance
                * power
                * pr

            return MonthlySolarProduction(

                month: item.month,

                irradiation: monthlyIrradiation,

                production: production
            )
        }

        // 5. Résultat annuel

        return SolarResult(

            installedPower: power,

            monthlyProductions: productions
        )
    }
}
