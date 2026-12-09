//
//  PVGISResult.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//

import Foundation

struct PVGISResult {

    let installedPower: Double

    let settings: PVGISSettings

    let annualProduction: Double

    let annualIrradiation: Double

    let monthlyProductions: [MonthlySolarProduction]

    let radiationDatabase: String?

    let startYear: Int?

    let endYear: Int?

    var specificYield: Double {

        guard installedPower > 0 else {
            return 0
        }

        return annualProduction / installedPower
    }

    var periodDescription: String? {

        guard let startYear,
              let endYear else {
            return nil
        }

        return "\(startYear) – \(endYear)"
    }
}
