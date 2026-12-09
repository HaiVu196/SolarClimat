//
//  FireSource.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//

import Foundation

enum FireSource: String, Codable, Hashable, CaseIterable, Sendable {

    case nrt = "VIIRS_NOAA20_NRT"

    case sp = "VIIRS_NOAA20_SP"

    var displayName: String {

        switch self {

        case .nrt:
            return "VIIRS NOAA-20 — Near Real-Time"

        case .sp:
            return "VIIRS NOAA-20 — Standard Processing"
        }
    }
}
