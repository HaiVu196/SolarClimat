//
//  ProfitabilityCalculator.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation

struct ProfitabilityCalculator {

    // MARK: - Erreurs

    enum CalculationError: LocalizedError {

        case invalidProduction
        case invalidInstallationCost
        case invalidSelfConsumptionRate
        case invalidElectricityPrice
        case invalidSalePrice
        case invalidSimulationDuration

        var errorDescription: String? {

            switch self {

            case .invalidProduction:
                return "La production solaire est invalide."

            case .invalidInstallationCost:
                return "Le coût de l’installation est invalide."

            case .invalidSelfConsumptionRate:
                return "Le taux d’autoconsommation doit être compris entre 0 et 100 %."

            case .invalidElectricityPrice:
                return "Le prix de l’électricité est invalide."

            case .invalidSalePrice:
                return "Le tarif de revente est invalide."

            case .invalidSimulationDuration:
                return "La durée de simulation est invalide."
            }
        }
    }

    // MARK: - Coût estimé

    static func estimatedInstallationCost(
        installedPower: Double
    ) -> Double {

        installedPower
            * EconomicConstants.installationCostPerKWp
    }

    // MARK: - Calcul de rentabilité

    static func calculate(
        annualProduction: Double,
        installedPower: Double,
        electricityPrice: Double,
        settings: ProfitabilitySettings,
        simulationYears: Int =
            EconomicConstants.simulationYears
    ) throws -> ProfitabilityResult {

        // 1. Vérification des données

        guard annualProduction.isFinite,
              annualProduction >= 0,
              installedPower.isFinite,
              installedPower > 0 else {

            throw CalculationError.invalidProduction
        }

        let cost = settings.installationCost
            ?? estimatedInstallationCost(
                installedPower: installedPower
            )

        guard cost.isFinite,
              cost > 0 else {

            throw CalculationError.invalidInstallationCost
        }

        let rate = settings.selfConsumptionRate

        guard rate.isFinite,
              (0...1).contains(rate) else {

            throw CalculationError.invalidSelfConsumptionRate
        }

        guard electricityPrice.isFinite,
              electricityPrice >= 0 else {

            throw CalculationError.invalidElectricityPrice
        }

        let salePrice = settings.surplusSalePrice

        guard salePrice.isFinite,
              salePrice >= 0 else {

            throw CalculationError.invalidSalePrice
        }

        guard (1...50).contains(simulationYears) else {

            throw CalculationError.invalidSimulationDuration
        }

        // 2. Répartition de la production

        let selfConsumedEnergy =
            annualProduction * rate

        let surplusEnergy =
            annualProduction * (1 - rate)

        // 3. Économies et revenus

        let annualSavings =
            selfConsumedEnergy * electricityPrice

        let annualSaleRevenue =
            surplusEnergy * salePrice

        let annualGain =
            annualSavings + annualSaleRevenue

        // 4. Gains cumulés

        let cumulativeGains =
            (0...simulationYears).map { year in

                YearlyGain(
                    year: year,
                    cumulativeGain:
                        annualGain * Double(year)
                )
            }

        // 5. Résultat

        return ProfitabilityResult(

            annualProduction: annualProduction,

            installedPower: installedPower,

            installationCost: cost,

            selfConsumedEnergy: selfConsumedEnergy,

            surplusEnergy: surplusEnergy,

            annualSavings: annualSavings,

            annualSaleRevenue: annualSaleRevenue,

            cumulativeGains: cumulativeGains
        )
    }
}
