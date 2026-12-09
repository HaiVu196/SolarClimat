//
//  ProfitabilitySettings.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//

import Foundation

struct ProfitabilitySettings: Codable, Hashable {

    var installationCost: Double? = nil

    var selfConsumptionRate: Double =
        EconomicConstants.defaultSelfConsumptionRate

    var surplusSalePrice: Double =
        EconomicConstants.surplusSalePrice
}
