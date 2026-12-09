//
//  ComparisonViewModel.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation
import Observation

@MainActor
@Observable
final class ComparisonViewModel {

    private(set) var firstPlace: Place?

    private(set) var secondPlace: Place?

    private(set) var state: LoadState<ComparisonResult> = .idle

    private let nasaService: NASAPowerService

    private let electricityService: ElectricityPriceService

    private let climateCache: ClimateCache

    private let solarCache: SolarCache

    private var currentRequestID: UUID?

    init(
        firstPlace: Place? = nil,
        nasaService: NASAPowerService? = nil,
        electricityService: ElectricityPriceService? = nil,
        climateCache: ClimateCache? = nil,
        solarCache: SolarCache? = nil
    ) {

        self.firstPlace = firstPlace

        self.nasaService =
            nasaService ?? NASAPowerService()

        self.electricityService =
            electricityService ?? ElectricityPriceService()

        self.climateCache =
            climateCache ?? ClimateCache()

        self.solarCache =
            solarCache ?? SolarCache()
    }

    // MARK: - Sélection des lieux

    func select(
        _ place: Place,
        for slot: ComparisonSlot
    ) {

        guard !isLoading else {
            return
        }

        switch slot {

        case .a:
            firstPlace = place

        case .b:
            secondPlace = place
        }

        state = .idle
    }

    func place(for slot: ComparisonSlot) -> Place? {

        slot == .a ? firstPlace : secondPlace
    }

    // MARK: - Validation

    var isLoading: Bool {

        if case .loading = state {
            return true
        }

        return false
    }
    
    var hasResult: Bool {

        if case .loaded = state {

            return true
        }

        return false
    }

    var areSamePlace: Bool {

        guard let firstPlace,
              let secondPlace else {

            return false
        }

        return abs(
            firstPlace.latitude - secondPlace.latitude
        ) < 0.00001

        && abs(
            firstPlace.longitude - secondPlace.longitude
        ) < 0.00001
    }

    var canCompare: Bool {

        firstPlace != nil

        && secondPlace != nil

        && !areSamePlace

        && !isLoading
    }

    // MARK: - Comparaison

    func compare(
        installation: SolarInstallation,
        settings: ProfitabilitySettings,
        forceRefresh: Bool = false
    ) async {

        guard canCompare,

              !Task.isCancelled,

              let firstPlace,

              let secondPlace else {

            return
        }

        let requestID = UUID()

        currentRequestID = requestID

        state = .loading

        do {

            // Même période climatique pour les deux lieux

            let endYear = Calendar(
                identifier: .gregorian
            ).component(.year, from: Date()) - 1

            // Un seul tarif CRE pour la comparaison

            let tariff = try await electricityService
                .fetchCurrentTariff(

                    subscribedPower:
                        EconomicConstants.defaultSubscribedPower
                )

            try Task.checkCancellation()

            // Premier lieu

            let first = try await loadPlace(

                firstPlace,

                endYear: endYear,

                tariff: tariff,

                installation: installation,

                settings: settings,

                forceRefresh: forceRefresh
            )

            try Task.checkCancellation()

            let second = try await loadPlace(

                secondPlace,

                endYear: endYear,

                tariff: tariff,

                installation: installation,

                settings: settings,

                forceRefresh: forceRefresh
            )

            try Task.checkCancellation()

            guard currentRequestID == requestID else {
                return
            }

            state = .loaded(

                ComparisonResult(

                    first: first,

                    second: second,

                    tariff: tariff,

                    settings: settings
                )
            )

        } catch {

            guard currentRequestID == requestID else {
                return
            }

            if Task.isCancelled || error is CancellationError {

                state = .idle

            } else {

                state = .failed(
                    error.localizedDescription
                )
            }
        }
    }

    // MARK: - Données d'un lieu

    
    private func loadPlace(
        _ place: Place,
        endYear: Int,
        tariff: ElectricityTariff,
        installation: SolarInstallation,
        settings: ProfitabilitySettings,
        forceRefresh: Bool
    ) async throws -> ComparisonPlaceResult {

        let climate = try await loadClimate(

            for: place,

            endYear: endYear,

            forceRefresh: forceRefresh
        )

        try Task.checkCancellation()

        let solar = try await loadSolar(

            for: place,

            installation: installation,

            forceRefresh: forceRefresh
        )

        try Task.checkCancellation()

        let profitability =
            try ProfitabilityCalculator.calculate(

                annualProduction:
                    solar.annualProduction,

                installedPower:
                    solar.installedPower,

                electricityPrice:
                    tariff.pricePerKWh,

                settings: settings
            )

        return ComparisonPlaceResult(

            place: place,

            climate: climate,

            solar: solar,

            profitability: profitability
        )
    }


    // MARK: - Climat et cache

    
    private func loadClimate(
        for place: Place,
        endYear: Int,
        forceRefresh: Bool
    ) async throws -> ClimateResult {

        if !forceRefresh,

           let cached = climateCache.load(
               for: place,
               endYear: endYear
           ),

           let result = try? ClimateCalculator.calculate(cached),

           result.firstPeriod.lowerBound == 1981,

           result.lastPeriod.upperBound == endYear {

            return result
        }

        let temperatures =
            try await nasaService.fetchAnnualTemperatures(

                for: place,

                startYear: 1981,

                endYear: endYear
            )

        try Task.checkCancellation()

        let result = try ClimateCalculator.calculate(
            temperatures
        )

        climateCache.save(

            temperatures,

            for: place,

            endYear: endYear
        )

        return result
    }


    // MARK: - Solaire et cache

    
    private func loadSolar(
        for place: Place,
        installation: SolarInstallation,
        forceRefresh: Bool
    ) async throws -> SolarResult {

        let resource: SolarResource

        if !forceRefresh,

           let cached = solarCache.load(for: place) {

            resource = cached

        } else {

            resource =
                try await nasaService.fetchMonthlyIrradiation(
                    for: place
                )

            try Task.checkCancellation()

            solarCache.save(

                resource,

                for: place
            )
        }

        return try SolarCalculator.calculate(

            irradiation: resource.months,

            installation: installation
        )
    }


    // MARK: - Annulation

    func cancelComparison() {

        currentRequestID = nil

        state = .idle
    }
}
