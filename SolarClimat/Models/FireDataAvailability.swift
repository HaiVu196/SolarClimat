//
//  FireDataAvailability.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//

import Foundation

struct FireDataAvailability: Codable, Hashable, Sendable {

    let source: FireSource

    let minDate: Date

    let maxDate: Date

    func contains(_ date: Date) -> Bool {

        date >= minDate && date <= maxDate
    }
}
