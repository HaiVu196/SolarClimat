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
    
    private(set) var selectedConfidenceLevels:
        Set<FireConfidence> = Set(FireConfidence.allCases)

    private var originalAnalysis: FireAnalysis?

    var originalDetectionCount: Int {

        originalAnalysis?.statistics.totalDetections ?? 0
    }

    var filteredDetectionCount: Int {

        guard case .loaded(let analysis) = state else {
            return 0
        }

        return analysis.statistics.totalDetections
    }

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
        
        originalAnalysis = nil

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

            originalAnalysis = analysis

            applyConfidenceFilters()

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

        originalAnalysis = nil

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
    
    // MARK: - Filtres de confiance

    func isConfidenceSelected(
        _ level: FireConfidence
    ) -> Bool {

        selectedConfidenceLevels.contains(level)
    }

    func setConfidence(
        _ level: FireConfidence,
        isIncluded: Bool
    ) {

        if isIncluded {

            selectedConfidenceLevels.insert(level)

        } else {

            selectedConfidenceLevels.remove(level)
        }

        applyConfidenceFilters()
    }

    func selectAllConfidenceLevels() {

        selectedConfidenceLevels =
            Set(FireConfidence.allCases)

        applyConfidenceFilters()
    }

    func deselectAllConfidenceLevels() {

        selectedConfidenceLevels.removeAll()

        applyConfidenceFilters()
    }

    // MARK: - Nombre initial par niveau

    func originalCount(
        for level: FireConfidence
    ) -> Int {

        originalAnalysis?
            .statistics
            .confidenceCounts
            .first {
                $0.level == level
            }?
            .count ?? 0
    }

    // MARK: - Application des filtres

    private func applyConfidenceFilters() {

        guard let original = originalAnalysis else {
            return
        }

        // Tous les niveaux sélectionnés :
        // réutiliser directement le résultat original.

        if selectedConfidenceLevels
            == Set(FireConfidence.allCases) {

            state = .loaded(original)

            return
        }

        do {

            // 1. Filtrer les données originales

            let filteredDetections =
                FireCalculator.filterDetections(

                    original.searchResult.detections,

                    confidenceLevels:
                        selectedConfidenceLevels
                )

            // 2. Recalculer les statistiques

            let statistics =
                try FireCalculator.calculate(

                    detections: filteredDetections,

                    startDate: original.startDate,

                    endDate: original.endDate
                )

            // 3. Préparer les points de la carte

            let mapDetections =
                FireCalculator.mapSample(

                    from: filteredDetections,

                    strongest:
                        statistics.strongestDetection
                )

            // 4. Conserver les informations des requêtes

            let filteredSearchResult = FireSearchResult(

                detections: filteredDetections,

                boundingBoxes:
                    original.searchResult.boundingBoxes,

                queries:
                    original.searchResult.queries
            )

            // 5. Construire le résultat filtré

            let filteredAnalysis = FireAnalysis(

                searchResult: filteredSearchResult,

                statistics: statistics,

                mapDetections: mapDetections,

                startDate: original.startDate,

                endDate: original.endDate,

                radiusKm: original.radiusKm
            )

            state = .loaded(filteredAnalysis)

        } catch {

            state = .failed(
                error.localizedDescription
            )
        }
    }

}
