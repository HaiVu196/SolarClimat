//
//  ProfitabilityResult.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation

struct ProfitabilityResult {

    let annualProduction: Double

    let installedPower: Double

    let installationCost: Double

    let selfConsumedEnergy: Double

    let surplusEnergy: Double

    let annualSavings: Double

    let annualSaleRevenue: Double

    let cumulativeGains: [YearlyGain]

    var annualGain: Double {

        annualSavings + annualSaleRevenue
    }

    var paybackYears: Double? {

        guard annualGain > 0 else {
            return nil
        }

        return installationCost / annualGain
    }
}

struct YearlyGain: Identifiable {

    let year: Int

    let cumulativeGain: Double

    var id: Int {
        year
    }
}
