//
//  YearTemperature.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//


import Foundation

struct YearTemperature: Identifiable, Codable, Hashable {

    let year: Int

    let temperature: Double

    var id: Int {
        year
    }
}
