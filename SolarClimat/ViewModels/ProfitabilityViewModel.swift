//
//  ProfitabilityViewModel.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation
import Observation

@MainActor
@Observable
final class ProfitabilityViewModel {

    private(set) var state: LoadState<ProfitabilityData> = .loading

    private(set) var result: ProfitabilityResult?

    private(set) var calculationError: String?

    private(set) var isSolarFromCache = false

    private var installation = SolarInstallation()

    private var settings = ProfitabilitySettings()

    private let solarService: NASAPowerService

    private let electricityService: ElectricityPriceService

    private let solarCache: SolarCache

    init(
        solarService: NASAPowerService? = nil,
        electricityService: ElectricityPriceService? = nil,
        solarCache: SolarCache? = nil
    ) {

        self.solarService =
            solarService ?? NASAPowerService()

        self.electricityService =
            electricityService ?? ElectricityPriceService()

        self.solarCache =
            solarCache ?? SolarCache()
    }

    // MARK: - Chargement des données

    func load(
        for place: Place,
        installation: SolarInstallation,
        settings: ProfitabilitySettings
    ) async {

        guard !Task.isCancelled else {
            return
        }

        self.installation = installation
        self.settings = settings

        state = .loading

        result = nil

        calculationError = nil

        isSolarFromCache = false

        do {

            // 1. Données solaires

            let resource: SolarResource

            if let cached = solarCache.load(for: place) {

                resource = cached

                isSolarFromCache = true

            } else {

                resource = try await solarService
                    .fetchMonthlyIrradiation(for: place)

                try Task.checkCancellation()

                solarCache.save(
                    resource,
                    for: place
                )
            }

            // 2. Tarif de l'électricité

            let tariff = try await electricityService
                .fetchCurrentTariff(
                    subscribedPower:
                        EconomicConstants.defaultSubscribedPower
                )

            try Task.checkCancellation()

            // 3. Données disponibles

            state = .loaded(
                ProfitabilityData(
                    solarResource: resource,
                    tariff: tariff
                )
            )

            recalculate()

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

    // MARK: - Modification des paramètres

    func updateParameters(
        installation: SolarInstallation,
        settings: ProfitabilitySettings
    ) {

        self.installation = installation

        self.settings = settings

        recalculate()
    }

    // MARK: - Coût de référence

    var estimatedCost: Double? {

        guard let power = try? SolarCalculator
            .installedPower(for: installation) else {

            return nil
        }

        let cost = ProfitabilityCalculator
            .estimatedInstallationCost(
                installedPower: power
            )

        guard cost.isFinite, cost > 0 else {
            return nil
        }

        return cost
    }

    // MARK: - Calcul de rentabilité

    private func recalculate() {

        guard case .loaded(let data) = state else {
            return
        }

        do {

            // Production photovoltaïque

            let solarResult = try SolarCalculator.calculate(

                irradiation: data.solarResource.months,

                installation: installation
            )

            // Rentabilité économique

            result = try ProfitabilityCalculator.calculate(

                annualProduction:
                    solarResult.annualProduction,

                installedPower:
                    solarResult.installedPower,

                electricityPrice:
                    data.tariff.pricePerKWh,

                settings: settings
            )

            calculationError = nil

        } catch {

            result = nil

            calculationError =
                error.localizedDescription
        }
    }

    // MARK: - Format de date

    func formattedDate(_ date: Date) -> String {

        let formatter = DateFormatter()

        formatter.locale = Locale(
            identifier: "fr_FR"
        )

        formatter.timeZone = TimeZone(
            identifier: "Europe/Paris"
        )

        formatter.dateFormat = "dd/MM/yyyy"

        return formatter.string(from: date)
    }
}
