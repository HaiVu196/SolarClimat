//
//  SolarInstallation.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation

struct SolarInstallation: Codable, Hashable {

    enum InputMode: String, Codable, CaseIterable {

        case surface

        case power
    }

    var mode: InputMode = .surface

    var surface: Double = 20

    var peakPower: Double = 4

    var efficiency: Double = 0.20

    var performanceRatio: Double = 0.80
}
