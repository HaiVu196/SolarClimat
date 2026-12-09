//
//  FireAnalysis.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//

import Foundation

struct FireAnalysis: Identifiable {

    let id = UUID()

    let searchResult: FireSearchResult

    let statistics: FireStatistics

    let mapDetections: [FireDetection]

    let startDate: Date

    let endDate: Date

    let radiusKm: Double
}
