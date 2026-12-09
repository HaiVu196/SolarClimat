//
//  PVGISViewModel.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//

import Foundation
import Observation

@MainActor
@Observable
final class PVGISViewModel {

    var settings = PVGISSettings()

    private(set) var state: LoadState<PVGISResult> = .idle

    private let service: PVGISService

    private var currentRequestID: UUID?

    init(service: PVGISService? = nil) {

        self.service = service ?? PVGISService()
    }

    var isLoading: Bool {

        if case .loading = state {
            return true
        }

        return false
    }

    // MARK: - Simulation

    func simulate(
        for place: Place,
        installedPower: Double
    ) async {

        guard !isLoading,
              !Task.isCancelled else {
            return
        }

        let requestID = UUID()

        currentRequestID = requestID

        let selectedSettings = settings

        state = .loading

        do {

            let result = try await service.fetchProduction(

                for: place,

                installedPower: installedPower,

                settings: selectedSettings
            )

            try Task.checkCancellation()

            guard currentRequestID == requestID else {
                return
            }

            state = .loaded(result)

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

    // MARK: - Réinitialisation

    func resetResult() {

        currentRequestID = nil

        state = .idle
    }

    func resetSettings() {

        settings = PVGISSettings()

        resetResult()
    }
}
