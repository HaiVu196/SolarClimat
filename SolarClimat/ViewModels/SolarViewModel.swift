//
//  SolarViewModel.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation
import Observation

@MainActor
@Observable
final class SolarViewModel {

    private(set) var state: LoadState<SolarResource> = .loading

    private(set) var result: SolarResult?

    private(set) var calculationError: String?

    private(set) var isFromCache = false

    private var installation = SolarInstallation()

    private let service: NASAPowerService

    private let cache: SolarCache

    init(
        service: NASAPowerService? = nil,
        cache: SolarCache? = nil
    ) {

        self.service = service ?? NASAPowerService()

        self.cache = cache ?? SolarCache()
    }

    // MARK: - Chargement des données

    func load(
        for place: Place,
        installation: SolarInstallation
    ) async {

        guard !Task.isCancelled else {
            return
        }

        self.installation = installation

        state = .loading

        result = nil

        calculationError = nil

        isFromCache = false

        do {

            let resource: SolarResource

            if let cached = cache.load(for: place) {

                resource = cached

                isFromCache = true

            } else {

                resource = try await service
                    .fetchMonthlyIrradiation(for: place)

                try Task.checkCancellation()

                cache.save(resource, for: place)
            }

            try Task.checkCancellation()

            state = .loaded(resource)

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

    // MARK: - Modification de l'installation

    func updateInstallation(
        _ installation: SolarInstallation
    ) {

        self.installation = installation

        recalculate()
    }

    // MARK: - Calcul de la production

    private func recalculate() {

        guard case .loaded(let resource) = state else {
            return
        }

        do {

            result = try SolarCalculator.calculate(

                irradiation: resource.months,

                installation: installation
            )

            calculationError = nil

        } catch {

            result = nil

            calculationError = error.localizedDescription
        }
    }
}
