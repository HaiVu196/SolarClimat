//
//  MonthlyIrradiation.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//

import Foundation

struct MonthlyIrradiation: Identifiable, Codable, Hashable {

    let month: Int

    let dailyIrradiation: Double

    var id: Int {
        month
    }
}

struct SolarResource: Codable {

    let months: [MonthlyIrradiation]

    let period: String?
}
