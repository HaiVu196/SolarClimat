//
//  ComparisonResult.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//

import Foundation

enum ComparisonSlot: String, Identifiable {

    case a
    case b

    var id: String { rawValue }

    var title: String {

        self == .a ? "Lieu A" : "Lieu B"
    }
}

struct ComparisonPlaceResult {

    let place: Place

    let climate: ClimateResult

    let solar: SolarResult

    let profitability: ProfitabilityResult
}

struct ComparisonResult {

    let first: ComparisonPlaceResult

    let second: ComparisonPlaceResult

    let tariff: ElectricityTariff

    let settings: ProfitabilitySettings
}
