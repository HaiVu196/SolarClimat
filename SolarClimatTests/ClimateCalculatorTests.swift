//
//  ClimateCalculatorTests.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//


import XCTest

@testable import SolarClimat

final class ClimateCalculatorTests: XCTestCase {

    // MARK: - Moyenne

    func testAverage() throws {

        let result = try XCTUnwrap(
            ClimateCalculator.average([10, 12, 14])
        )

        XCTAssertEqual(
            result,
            12,
            accuracy: 0.001
        )
    }

    func testAverageWithEmptyData() {

        XCTAssertNil(
            ClimateCalculator.average([])
        )
    }

    // MARK: - Données réelles de Paris

    func testParisWarming() throws {

        let values: [Double] = [

            // 1981 - 1990
            9.75, 10.22, 10.07, 9.64, 8.79,
            9.38, 9.28, 10.61, 10.98, 11.58,

            // 1991 - 2000
            10.54, 10.83, 10.15, 11.20, 10.84,
            9.37, 10.79, 10.56, 11.17, 10.92,

            // 2001 - 2010
            10.44, 11.06, 11.01, 10.76, 10.98,
            11.16, 11.11, 10.38, 10.61, 9.47,

            // 2011 - 2020
            11.61, 10.52, 10.04, 11.37, 11.11,
            10.58, 11.19, 11.66, 11.47, 12.13,

            // 2021 - 2025
            10.76, 12.38, 12.55, 11.72, 11.89
        ]

        let temperatures = values.enumerated().map {

            YearTemperature(
                year: 1981 + $0.offset,
                temperature: $0.element
            )
        }

        let result = try ClimateCalculator.calculate(
            temperatures
        )

        XCTAssertEqual(
            result.temperatures.count,
            45
        )

        XCTAssertEqual(
            result.firstPeriod,
            1981...1990
        )

        XCTAssertEqual(
            result.lastPeriod,
            2016...2025
        )

        XCTAssertEqual(
            result.firstPeriodAverage,
            10.03,
            accuracy: 0.001
        )

        XCTAssertEqual(
            result.lastPeriodAverage,
            11.633,
            accuracy: 0.001
        )

        XCTAssertEqual(
            result.warming,
            1.603,
            accuracy: 0.001
        )
    }

    // MARK: - Données insuffisantes

    func testInsufficientData() {

        let temperatures = [

            YearTemperature(
                year: 1981,
                temperature: 9.75
            )
        ]

        XCTAssertThrowsError(
            try ClimateCalculator.calculate(
                temperatures
            )
        )
    }

    // MARK: - Refroidissement

    func testCooling() throws {

        let temperatures = (1981...2000).map {

            YearTemperature(
                year: $0,
                temperature: $0 < 1991 ? 12 : 10
            )
        }

        let result = try ClimateCalculator.calculate(
            temperatures
        )

        XCTAssertEqual(
            result.warming,
            -2,
            accuracy: 0.001
        )
    }

    // MARK: - Année manquante

    func testMissingYear() {

        let temperatures = (1981...2001)
            .filter { $0 != 1990 }
            .map {
                YearTemperature(
                    year: $0,
                    temperature: 10
                )
            }

        XCTAssertThrowsError(
            try ClimateCalculator.calculate(
                temperatures
            )
        )
    }
}
