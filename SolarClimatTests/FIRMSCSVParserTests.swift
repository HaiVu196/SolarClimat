//
//  FIRMSCSVParserTests.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation
import XCTest

@testable import SolarClimat

final class FIRMSCSVParserTests: XCTestCase {

    private let header =
        "latitude,longitude,acq_date,acq_time,satellite,confidence,frp,daynight"

    // MARK: - Disponibilité

    func testParseAvailability() throws {

        let csv = """
        data_id,min_date,max_date
        MODIS_NRT,2026-01-01,2026-12-09
        VIIRS_NOAA20_SP,2025-01-01,2026-07-31
        VIIRS_NOAA20_NRT,2026-08-01,2026-12-09
        """

        let result = try FIRMSCSVParser
            .parseAvailability(csv)

        XCTAssertEqual(result.count, 2)

        XCTAssertEqual(result.first?.source, .sp)

        XCTAssertEqual(result.last?.source, .nrt)

        let sp = try XCTUnwrap(result.first)

        XCTAssertEqual(

            FIRMSDate.format(sp.maxDate),

            "2026-07-31"
        )
    }

    // MARK: - Détections

    func testParseDetections() throws {

        let csv = """
        \(header)
        44.8378,-0.5792,2026-07-18,631,N20,n,18.6,D
        44.9123,-0.6821,2026-07-18,1425,N20,h,54.2,D
        """

        let result = try FIRMSCSVParser
            .parseDetections(
                csv,
                source: .nrt
            )

        XCTAssertEqual(result.count, 2)

        let first = try XCTUnwrap(result.first)

        XCTAssertEqual(
            first.latitude,
            44.8378,
            accuracy: 0.00001
        )

        XCTAssertEqual(
            first.longitude,
            -0.5792,
            accuracy: 0.00001
        )

        XCTAssertEqual(
            first.acquisitionTime,
            "06:31"
        )

        XCTAssertEqual(
            first.confidenceLabel,
            "Nominale"
        )

        XCTAssertEqual(
            try XCTUnwrap(first.frp),
            18.6,
            accuracy: 0.001
        )

        XCTAssertEqual(first.source, .nrt)
    }

    // MARK: - Aucune détection

    func testEmptyDetections() throws {

        let result = try FIRMSCSVParser
            .parseDetections(
                header,
                source: .sp
            )

        XCTAssertTrue(result.isEmpty)
    }

    // MARK: - FRP manquante

    func testMissingFRP() throws {

        let csv = """
        \(header)
        44.8378,-0.5792,2026-07-18,631,N20,n,,D
        """

        let result = try FIRMSCSVParser
            .parseDetections(
                csv,
                source: .sp
            )

        let first = try XCTUnwrap(result.first)

        XCTAssertNil(first.frp)
    }

    // MARK: - Coordonnées invalides

    func testInvalidCoordinates() {

        let csv = """
        \(header)
        95,-0.5792,2026-07-18,631,N20,n,18.6,D
        """

        XCTAssertThrowsError(

            try FIRMSCSVParser.parseDetections(
                csv,
                source: .sp
            )
        )
    }

    // MARK: - Heure invalide

    func testInvalidTime() {

        let csv = """
        \(header)
        44.8378,-0.5792,2026-07-18,2460,N20,n,18.6,D
        """

        XCTAssertThrowsError(

            try FIRMSCSVParser.parseDetections(
                csv,
                source: .sp
            )
        )
    }

    // MARK: - Réponse serveur invalide

    func testInvalidResponse() {

        XCTAssertThrowsError(

            try FIRMSCSVParser.parseDetections(

                "Invalid MAP_KEY",

                source: .nrt
            )
        )
    }
}
