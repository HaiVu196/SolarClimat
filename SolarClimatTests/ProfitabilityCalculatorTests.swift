//
//  ProfitabilityCalculatorTests.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import XCTest

@testable import SolarClimat

final class ProfitabilityCalculatorTests: XCTestCase {

    // MARK: - Coût estimé

    func testEstimatedInstallationCost() {

        let cost = ProfitabilityCalculator
            .estimatedInstallationCost(
                installedPower: 4
            )

        XCTAssertEqual(
            cost,
            10000,
            accuracy: 0.001
        )
    }

    // MARK: - Rentabilité de Paris

    func testParisProfitability() throws {

        let result = try ProfitabilityCalculator.calculate(

            annualProduction: 3872.45568,

            installedPower: 4,

            electricityPrice: 0.2001,

            settings: ProfitabilitySettings()
        )

        XCTAssertEqual(
            result.installationCost,
            10000,
            accuracy: 0.001
        )

        XCTAssertEqual(
            result.selfConsumedEnergy,
            2323.473408,
            accuracy: 0.001
        )

        XCTAssertEqual(
            result.surplusEnergy,
            1548.982272,
            accuracy: 0.001
        )

        XCTAssertEqual(
            result.annualSavings,
            464.9270289408,
            accuracy: 0.001
        )

        XCTAssertEqual(
            result.annualSaleRevenue,
            17.038804992,
            accuracy: 0.001
        )

        XCTAssertEqual(
            result.annualGain,
            481.9658339328,
            accuracy: 0.001
        )

        let payback = try XCTUnwrap(
            result.paybackYears
        )

        XCTAssertEqual(
            payback,
            20.74835869,
            accuracy: 0.001
        )
    }

    // MARK: - Devis personnalisé

    func testCustomInstallationCost() throws {

        var settings = ProfitabilitySettings()

        settings.installationCost = 8000

        let result = try ProfitabilityCalculator.calculate(

            annualProduction: 4000,

            installedPower: 4,

            electricityPrice: 0.20,

            settings: settings
        )

        XCTAssertEqual(
            result.installationCost,
            8000,
            accuracy: 0.001
        )
    }

    // MARK: - Autoconsommation totale

    func testFullSelfConsumption() throws {

        var settings = ProfitabilitySettings()

        settings.selfConsumptionRate = 1

        let result = try ProfitabilityCalculator.calculate(

            annualProduction: 4000,

            installedPower: 4,

            electricityPrice: 0.20,

            settings: settings
        )

        XCTAssertEqual(
            result.annualGain,
            800,
            accuracy: 0.001
        )

        XCTAssertEqual(
            result.surplusEnergy,
            0,
            accuracy: 0.001
        )
    }

    // MARK: - Absence d'autoconsommation

    func testNoSelfConsumption() throws {

        var settings = ProfitabilitySettings()

        settings.selfConsumptionRate = 0

        let result = try ProfitabilityCalculator.calculate(

            annualProduction: 4000,

            installedPower: 4,

            electricityPrice: 0.20,

            settings: settings
        )

        XCTAssertEqual(
            result.annualGain,
            44,
            accuracy: 0.001
        )
    }

    // MARK: - Absence de gain

    func testZeroGain() throws {

        let result = try ProfitabilityCalculator.calculate(

            annualProduction: 0,

            installedPower: 4,

            electricityPrice: 0.20,

            settings: ProfitabilitySettings()
        )

        XCTAssertEqual(result.annualGain, 0)

        XCTAssertNil(result.paybackYears)
    }

    // MARK: - Paramètres invalides

    func testInvalidSelfConsumptionRate() {

        var settings = ProfitabilitySettings()

        settings.selfConsumptionRate = 1.5

        XCTAssertThrowsError(

            try ProfitabilityCalculator.calculate(

                annualProduction: 4000,

                installedPower: 4,

                electricityPrice: 0.20,

                settings: settings
            )
        )
    }

    func testInvalidInstallationCost() {

        var settings = ProfitabilitySettings()

        settings.installationCost = -5000

        XCTAssertThrowsError(

            try ProfitabilityCalculator.calculate(

                annualProduction: 4000,

                installedPower: 4,

                electricityPrice: 0.20,

                settings: settings
            )
        )
    }

    // MARK: - Gains cumulés

    func testCumulativeGains() throws {

        var settings = ProfitabilitySettings()

        settings.selfConsumptionRate = 1

        let result = try ProfitabilityCalculator.calculate(

            annualProduction: 4000,

            installedPower: 4,

            electricityPrice: 0.20,

            settings: settings,

            simulationYears: 25
        )

        XCTAssertEqual(
            result.cumulativeGains.count,
            26
        )

        let lastYear = try XCTUnwrap(
            result.cumulativeGains.last
        )

        XCTAssertEqual(lastYear.year, 25)

        XCTAssertEqual(
            lastYear.cumulativeGain,
            20000,
            accuracy: 0.001
        )
    }
}
