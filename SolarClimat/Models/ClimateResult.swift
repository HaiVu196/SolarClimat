//
//  ClimateResult.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//


import Foundation

struct ClimateResult {

    let temperatures: [YearTemperature]

    let firstPeriod: ClosedRange<Int>

    let lastPeriod: ClosedRange<Int>

    let firstPeriodAverage: Double

    let lastPeriodAverage: Double

    var warming: Double {

        lastPeriodAverage - firstPeriodAverage
    }
}
