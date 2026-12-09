//
//  FireQueryPlanner.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation

struct FireQueryPlanner {

    static let maximumDaysPerQuery = 5

    static let maximumPeriodDays = 366

    enum PlanningError: LocalizedError {

        case invalidPeriod

        case periodTooLong

        case unavailableDate(String)

        var errorDescription: String? {

            switch self {

            case .invalidPeriod:

                return "La période sélectionnée est invalide."

            case .periodTooLong:

                return "La période ne peut pas dépasser 366 jours."

            case .unavailableDate(let date):

                return "Aucune donnée FIRMS disponible pour le \(date)."
            }
        }
    }

    // MARK: - Planification

    static func plan(
        startDate: Date,
        endDate: Date,
        availability: [FireDataAvailability]
    ) throws -> [FireQuery] {

        let calendar = FIRMSDate.calendar

        let start = FIRMSDate.startOfDay(startDate)

        let end = FIRMSDate.startOfDay(endDate)

        guard start <= end else {

            throw PlanningError.invalidPeriod
        }

        let difference = calendar.dateComponents(
            [.day],
            from: start,
            to: end
        ).day ?? 0

        let totalDays = difference + 1

        guard totalDays <= maximumPeriodDays else {

            throw PlanningError.periodTooLong
        }

        var queries: [FireQuery] = []

        // Examiner chaque journée de la période

        for offset in 0..<totalDays {

            guard let date = calendar.date(
                byAdding: .day,
                value: offset,
                to: start
            ) else {

                throw PlanningError.invalidPeriod
            }

            // Sélection de la source

            guard let source = preferredSource(
                for: date,
                availability: availability
            ) else {

                throw PlanningError.unavailableDate(
                    FIRMSDate.format(date)
                )
            }

            // Regrouper les jours consécutifs

            if let last = queries.last,

               last.source == source,

               last.dayCount < maximumDaysPerQuery {

                queries.removeLast()

                queries.append(

                    FireQuery(
                        source: source,
                        startDate: last.startDate,
                        dayCount: last.dayCount + 1
                    )
                )

            } else {

                queries.append(

                    FireQuery(
                        source: source,
                        startDate: date,
                        dayCount: 1
                    )
                )
            }
        }

        return queries
    }

    // MARK: - Choix SP / NRT

    private static func preferredSource(
        for date: Date,
        availability: [FireDataAvailability]
    ) -> FireSource? {

        // Priorité aux données standardisées

        if availability.contains(where: {

            $0.source == .sp && $0.contains(date)

        }) {

            return .sp
        }

        // Sinon données quasi temps réel

        if availability.contains(where: {

            $0.source == .nrt && $0.contains(date)

        }) {

            return .nrt
        }

        return nil
    }
}
