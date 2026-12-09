//
//  FireCalculator.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation

struct FireCalculator {

    enum CalculationError: LocalizedError {

        case invalidPeriod

        case periodTooLong

        case detectionOutsidePeriod

        var errorDescription: String? {

            switch self {

            case .invalidPeriod:
                return "La période sélectionnée est invalide."

            case .periodTooLong:
                return "La période ne peut pas dépasser 366 jours."

            case .detectionOutsidePeriod:
                return "Une détection se trouve en dehors de la période demandée."
            }
        }
    }

    // MARK: - Statistiques

    static func calculate(
        detections: [FireDetection],
        startDate: Date,
        endDate: Date
    ) throws -> FireStatistics {

        let calendar = FIRMSDate.calendar

        let start = FIRMSDate.startOfDay(startDate)

        let end = FIRMSDate.startOfDay(endDate)

        guard start <= end else {

            throw CalculationError.invalidPeriod
        }

        guard let difference = calendar.dateComponents(
            [.day],
            from: start,
            to: end
        ).day else {

            throw CalculationError.invalidPeriod
        }

        let totalDays = difference + 1

        guard totalDays <= FireQueryPlanner.maximumPeriodDays else {

            throw CalculationError.periodTooLong
        }

        // 1. Nombre de détections par jour

        var countsByDate: [Date: Int] = [:]

        // 2. Niveaux de confiance

        var countsByConfidence: [FireConfidence: Int] = [:]

        // 3. Détection avec la FRP maximale

        var strongestDetection: FireDetection?

        for detection in detections {

            let day = FIRMSDate.startOfDay(
                detection.acquisitionDate
            )

            guard day >= start, day <= end else {

                throw CalculationError.detectionOutsidePeriod
            }

            countsByDate[day, default: 0] += 1

            let confidence = confidenceLevel(
                detection.confidence
            )

            countsByConfidence[confidence, default: 0] += 1

            if let frp = detection.frp,

               frp.isFinite,

               frp >= 0 {

                if let currentMaximum = strongestDetection?.frp {

                    if frp > currentMaximum {

                        strongestDetection = detection
                    }

                } else {

                    strongestDetection = detection
                }
            }
        }

        // 4. Construire tous les jours de la période

        var dailyCounts: [DailyFireCount] = []

        var mostActiveDay: DailyFireCount?

        for offset in 0..<totalDays {

            guard let date = calendar.date(
                byAdding: .day,
                value: offset,
                to: start
            ) else {

                throw CalculationError.invalidPeriod
            }

            let count = countsByDate[date, default: 0]

            let item = DailyFireCount(
                date: date,
                count: count
            )

            dailyCounts.append(item)

            if count > 0,

               count > (mostActiveDay?.count ?? 0) {

                mostActiveDay = item
            }
        }

        // 5. Répartition de la confiance

        let confidenceCounts =
            FireConfidence.allCases.map { level in

                let count = countsByConfidence[
                    level,
                    default: 0
                ]

                let fraction = detections.isEmpty

                    ? 0

                    : Double(count)
                        / Double(detections.count)

                return FireConfidenceCount(

                    level: level,

                    count: count,

                    fraction: fraction
                )
            }

        // 6. Résultat final

        return FireStatistics(

            totalDetections: detections.count,

            dailyCounts: dailyCounts,

            mostActiveDay: mostActiveDay,

            strongestDetection: strongestDetection,

            confidenceCounts: confidenceCounts
        )
    }

    // MARK: - Niveau de confiance

    private static func confidenceLevel(
        _ value: String
    ) -> FireConfidence {

        FireConfidence(code: value)
    }
}
extension FireCalculator {

    static func mapSample(
        from detections: [FireDetection],
        strongest: FireDetection?,
        limit: Int = 300
    ) -> [FireDetection] {

        guard limit > 0 else {
            return []
        }

        guard detections.count > limit else {
            return detections
        }

        if limit == 1 {

            return Array(
                [strongest ?? detections[0]]
            )
        }

        // Échantillonnage sur toute la liste

        var sample = (0..<limit).map { index in

            let position = Int(
                Double(index)
                * Double(detections.count - 1)
                / Double(limit - 1)
            )

            return detections[position]
        }

        // Conserver la détection la plus intense

        if let strongest,

           !sample.contains(where: {
               $0.id == strongest.id
           }) {

            sample[limit - 1] = strongest
        }

        return sample
    }
}
extension FireCalculator {

    static func filterDetections(
        _ detections: [FireDetection],
        confidenceLevels: Set<FireConfidence>
    ) -> [FireDetection] {

        detections.filter { detection in

            confidenceLevels.contains(
                FireConfidence(
                    code: detection.confidence
                )
            )
        }
    }
}
