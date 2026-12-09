//
//  ElectricityTariff.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//

import Foundation

struct ElectricityTariff: Codable, Hashable {

    let startDate: Date

    let endDate: Date?

    let subscribedPower: Int

    let annualSubscription: Double

    let pricePerKWh: Double
}
