//
//  ElectricityTariffParserTests.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation
import XCTest

@testable import SolarClimat

final class ElectricityTariffParserTests: XCTestCase {

    private let csv = """
    DATE_DEBUT;DATE_FIN;P_SOUSCRITE;PART_FIXE_HT;PART_FIXE_TTC;PART_VARIABLE_HT;PART_VARIABLE_TTC
    01/02/2026;31/07/2026;6;141,6;188,2;0,1308;0,1940
    01/08/2026;;6;143,28;190,81;0,1361;0,2001
    01/08/2026;;9;178,8;239,84;0,1348;0,1985
    """

    private func makeDate(
        _ value: String
    ) throws -> Date {

        let formatter = DateFormatter()

        formatter.locale = Locale(
            identifier: "fr_FR"
        )

        formatter.calendar = Calendar(
            identifier: .gregorian
        )

        formatter.timeZone = TimeZone(
            identifier: "Europe/Paris"
        )

        formatter.dateFormat = "dd/MM/yyyy"

        return try XCTUnwrap(
            formatter.date(from: value)
        )
    }

    func testParseCSV() throws {

        let tariffs = try ElectricityTariffParser.parse(
            csv
        )

        XCTAssertEqual(tariffs.count, 3)

        XCTAssertNil(tariffs[1].endDate)

        XCTAssertEqual(
            tariffs[1].pricePerKWh,
            0.2001,
            accuracy: 0.00001
        )

        XCTAssertEqual(
            tariffs[1].annualSubscription,
            190.81,
            accuracy: 0.001
        )
    }

    func testCurrentTariff6kVA() throws {

        let tariffs = try ElectricityTariffParser.parse(
            csv
        )

        let date = try makeDate("09/12/2026")

        let result = try ElectricityTariffParser
            .currentTariff(
                from: tariffs,
                subscribedPower: 6,
                on: date
            )

        XCTAssertEqual(
            result.pricePerKWh,
            0.2001,
            accuracy: 0.00001
        )
    }

    func testPreviousTariff() throws {

        let tariffs = try ElectricityTariffParser.parse(
            csv
        )

        let date = try makeDate("15/05/2026")

        let result = try ElectricityTariffParser
            .currentTariff(
                from: tariffs,
                subscribedPower: 6,
                on: date
            )

        XCTAssertEqual(
            result.pricePerKWh,
            0.1940,
            accuracy: 0.00001
        )
    }

    func testTariff9kVA() throws {

        let tariffs = try ElectricityTariffParser.parse(
            csv
        )

        let date = try makeDate("09/12/2026")

        let result = try ElectricityTariffParser
            .currentTariff(
                from: tariffs,
                subscribedPower: 9,
                on: date
            )

        XCTAssertEqual(
            result.pricePerKWh,
            0.1985,
            accuracy: 0.00001
        )
    }

    func testTariffNotFound() throws {

        let tariffs = try ElectricityTariffParser.parse(
            csv
        )

        let date = try makeDate("09/12/2026")

        XCTAssertThrowsError(

            try ElectricityTariffParser.currentTariff(

                from: tariffs,

                subscribedPower: 100,

                on: date
            )
        )
    }
}
