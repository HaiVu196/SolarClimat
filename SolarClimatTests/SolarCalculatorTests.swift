//
//  SolarCalculatorTests.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import XCTest

@testable import SolarClimat

final class SolarCalculatorTests: XCTestCase {

    private func parisIrradiation() -> [MonthlyIrradiation] {

        let values: [Double] = [

            0.9631, 1.7741, 3.0130,

            4.5415, 5.2450, 5.8135,

            5.6314, 4.8055, 3.7361,

            2.2075, 1.1690, 0.8011
        ]

        return values.enumerated().map {

            MonthlyIrradiation(

                month: $0.offset + 1,

                dailyIrradiation: $0.element
            )
        }
    }

    // MARK: - Puissance crête

    func testInstalledPowerFromSurface() throws {

        let installation = SolarInstallation()

        let power = try SolarCalculator.installedPower(
            for: installation
        )

        XCTAssertEqual(
            power,
            4.0,
            accuracy: 0.001
        )
    }

    // MARK: - Production annuelle

    func testParisAnnualProduction() throws {

        let result = try SolarCalculator.calculate(

            irradiation: parisIrradiation(),

            installation: SolarInstallation()
        )

        XCTAssertEqual(
            result.monthlyProductions.count,
            12
        )

        XCTAssertEqual(
            result.annualIrradiation,
            1210.1424,
            accuracy: 0.001
        )

        XCTAssertEqual(
            result.annualProduction,
            3872.45568,
            accuracy: 0.001
        )
    }

    // MARK: - Production de juin

    func testJuneProduction() throws {

        let result = try SolarCalculator.calculate(

            irradiation: parisIrradiation(),

            installation: SolarInstallation()
        )

        let june = try XCTUnwrap(

            result.monthlyProductions.first {
                $0.month == 6
            }
        )

        XCTAssertEqual(
            june.production,
            558.096,
            accuracy: 0.001
        )
    }

    // MARK: - Comparaison surface / puissance

    func testSurfaceAndPowerAreEquivalent() throws {

        var installation = SolarInstallation()

        let surfaceResult = try SolarCalculator.calculate(

            irradiation: parisIrradiation(),

            installation: installation
        )

        installation.mode = .power

        installation.peakPower = 4

        let powerResult = try SolarCalculator.calculate(

            irradiation: parisIrradiation(),

            installation: installation
        )

        XCTAssertEqual(

            surfaceResult.annualProduction,

            powerResult.annualProduction,

            accuracy: 0.001
        )
    }

    // MARK: - Surface invalide

    func testInvalidSurface() {

        var installation = SolarInstallation()

        installation.surface = -20

        XCTAssertThrowsError(

            try SolarCalculator.calculate(

                irradiation: parisIrradiation(),

                installation: installation
            )
        )
    }

    // MARK: - PR invalide

    func testInvalidPerformanceRatio() {

        var installation = SolarInstallation()

        installation.performanceRatio = 1.5

        XCTAssertThrowsError(

            try SolarCalculator.calculate(

                irradiation: parisIrradiation(),

                installation: installation
            )
        )
    }

    // MARK: - Données manquantes

    func testMissingMonth() {

        let incomplete = Array(
            parisIrradiation().dropLast()
        )

        XCTAssertThrowsError(

            try SolarCalculator.calculate(

                irradiation: incomplete,

                installation: SolarInstallation()
            )
        )
    }
}
