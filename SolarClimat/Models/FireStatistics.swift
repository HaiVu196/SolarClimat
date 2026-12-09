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

enum FireConfidence: String, CaseIterable {

    case low = "Faible"

    case nominal = "Nominale"

    case high = "Élevée"

    case unknown = "Inconnue"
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
