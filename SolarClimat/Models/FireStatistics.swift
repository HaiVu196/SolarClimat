//
//  FireStatistics.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation

struct DailyFireCount: Identifiable {

    let date: Date

    let count: Int

    var id: Date {
        date
    }
}

enum FireConfidence: String, CaseIterable, Hashable {

    case low = "Faible"

    case nominal = "Nominale"

    case high = "Élevée"

    case unknown = "Inconnue"

    init(code: String) {

        switch code
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased() {

        case "l":
            self = .low

        case "n":
            self = .nominal

        case "h":
            self = .high

        default:
            self = .unknown
        }
    }
}

struct FireConfidenceCount: Identifiable {

    let level: FireConfidence

    let count: Int

    let fraction: Double

    var id: FireConfidence {
        level
    }
}

struct FireStatistics {

    let totalDetections: Int

    let dailyCounts: [DailyFireCount]

    let mostActiveDay: DailyFireCount?

    let strongestDetection: FireDetection?

    let confidenceCounts: [FireConfidenceCount]

    var maximumFRP: Double? {

        strongestDetection?.frp
    }

    var activeDays: Int {

        dailyCounts.filter {
            $0.count > 0
        }.count
    }

    var totalDays: Int {

        dailyCounts.count
    }
}
