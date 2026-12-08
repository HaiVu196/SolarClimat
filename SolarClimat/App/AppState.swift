//
//  AppState.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//


import Foundation
import Observation

@MainActor
@Observable
final class AppState {
    var selectedPlace: Place?

    func selectPlace(_ place: Place) {
        selectedPlace = place
    }

    func clearPlace() {
        selectedPlace = nil
    }
}
