//
//  MonthlySolarProduction.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//

import Foundation

struct MonthlySolarProduction: Identifiable, Codable {

    let month: Int

    let irradiation: Double

    let production: Double

    var id: Int {
        month
    }
}
