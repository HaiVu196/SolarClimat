//
//  FireViewModel.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation
import Observation

@MainActor
@Observable
final class FireViewModel {

    private(set) var state: LoadState<FireAnalysis> = .idle

    var startDate: Date

    var endDate: Date

    var radiusKm: Double = 100

    private let service: FIRMSService

    private var currentRequestID: UUID?

    init(service: FIRMSService? = nil) {

        self.service = service ?? FIRMSService()

        let today = FIRMSDate.startOfDay(Date())

        self.endDate = today

        self.startDate = FIRMSDate.calendar.date(
            byAdding: .day,
            value: -6,
            to: today
        ) ?? today
    }

    // MARK: - État du chargement

    var isLoading: Bool {

        if case .loading = state {

            return true
        }

        return false
    }

    // MARK: - Durée de la période

    var selectedDayCount: Int {

        let start = FIRMSDate.startOfDay(startDate)

        let end = FIRMSDate.startOfDay(endDate)

        guard start <= end else {

            return 0
        }

        let difference = FIRMSDate.calendar.dateComponents(
            [.day],
            from: start,
            to: end
        ).day ?? 0

        return difference + 1
    }

    // MARK: - Validation

    var canSearch: Bool {

        !isLoading

        && (1...FireQueryPlanner.maximumPeriodDays)
            .contains(selectedDayCount)

        && (10...200).contains(radiusKm)

        && FIRMSDate.startOfDay(endDate)
            <= FIRMSDate.startOfDay(Date())
    }

    // MARK: - Recherche

    func search(for place: Place) async {

        guard canSearch, !Task.isCancelled else {

            return
        }

        let requestID = UUID()

        currentRequestID = requestID

        // Conserver les paramètres de cette recherche

        let start = FIRMSDate.startOfDay(startDate)

        let end = FIRMSDate.startOfDay(endDate)

        let radius = radiusKm

        state = .loading

        do {

            // 1. Récupération des détections

            let searchResult = try await service.search(

                for: place,

                radiusKm: radius,

                startDate: start,

                endDate: end
            )

            try Task.checkCancellation()

            guard currentRequestID == requestID else {

                return
            }

            // 2. Calcul des statistiques

            let statistics = try FireCalculator.calculate(

                detections: searchResult.detections,

                startDate: start,

                endDate: end
            )

            // 3. Construction du résultat

            let mapDetections = FireCalculator.mapSample(
                from: searchResult.detections,
                strongest: statistics.strongestDetection
            )

            let analysis = FireAnalysis(

                searchResult: searchResult,

                statistics: statistics,

                mapDetections: mapDetections,

                startDate: start,

                endDate: end,

                radiusKm: radius
            )

            // 4. Mise à jour de l'interface

            state = .loaded(analysis)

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

    // MARK: - Réinitialisation du résultat

    func resetResult() {

        currentRequestID = nil

        state = .idle
    }

    // MARK: - Format de date

    func formattedDate(_ date: Date) -> String {

        let formatter = DateFormatter()

        formatter.locale = Locale(
            identifier: "fr_FR"
        )

        formatter.calendar = FIRMSDate.calendar

        formatter.timeZone = FIRMSDate.calendar.timeZone

        formatter.dateFormat = "dd/MM/yyyy"

        return formatter.string(from: date)
    }
}
