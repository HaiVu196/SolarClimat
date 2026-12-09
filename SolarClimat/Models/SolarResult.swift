//
//  Untitled.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation

struct SolarResult {

    let installedPower: Double

    let monthlyProductions: [MonthlySolarProduction]

    var annualIrradiation: Double {

        monthlyProductions
            .map(\.irradiation)
            .reduce(0, +)
    }

    var annualProduction: Double {

        monthlyProductions
            .map(\.production)
            .reduce(0, +)
    }

    var averageMonthlyProduction: Double {

        guard !monthlyProductions.isEmpty else {
            return 0
        }

        return annualProduction
            / Double(monthlyProductions.count)
    }

    var specificYield: Double {

        guard installedPower > 0 else {
            return 0
        }

        return annualProduction / installedPower
    }
}
