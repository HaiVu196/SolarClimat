//
//  EconomicConstants.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//

import Foundation

enum EconomicConstants {

    // Coût de référence résidentiel, sujet 2026

    static let installationCostPerKWp = 2500.0

    // Arrêté du 1er juin 2026
    // Applicable à partir du 5 juin 2026

    static let surplusSalePrice = 0.011

    static let surplusTariffDate = "05/06/2026"

    static let surplusTariffSource =
        "https://www.legifrance.gouv.fr/eli/arrete/2026/6/1/ECOR2609281A/jo/texte"

    // Hypothèses de simulation

    static let defaultSelfConsumptionRate = 0.60

    static let defaultSubscribedPower = 6

    static let simulationYears = 25
}
