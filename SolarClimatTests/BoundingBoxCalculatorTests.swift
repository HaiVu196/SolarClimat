//
//  BoundingBoxCalculatorTests.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import XCTest

@testable import SolarClimat

final class BoundingBoxCalculatorTests: XCTestCase {

    func testParisBoundingBox() throws {

        let boxes = try BoundingBoxCalculator.calculate(
            latitude: 48.8566,
            longitude: 2.3522,
            radiusKm: 100
        )

        XCTAssertEqual(boxes.count, 1)

        let box = try XCTUnwrap(boxes.first)

        XCTAssertEqual(
            box.south,
            47.9573,
            accuracy: 0.001
        )

        XCTAssertEqual(
            box.north,
            49.7559,
            accuracy: 0.001
        )

        XCTAssertLessThan(box.west, 2.3522)

        XCTAssertGreaterThan(box.east, 2.3522)
    }

    func testLongitudeCorrection() throws {

        let equator = try XCTUnwrap(

            BoundingBoxCalculator.calculate(
                latitude: 0,
                longitude: 0,
                radiusKm: 100
            ).first
        )

        let northern = try XCTUnwrap(

            BoundingBoxCalculator.calculate(
                latitude: 60,
                longitude: 0,
                radiusKm: 100
            ).first
        )

        XCTAssertGreaterThan(
            northern.east,
            equator.east
        )
    }

    func testAntimeridian() throws {

        let boxes = try BoundingBoxCalculator.calculate(
            latitude: 0,
            longitude: 179.8,
            radiusKm: 100
        )

        XCTAssertEqual(boxes.count, 2)

        XCTAssertTrue(boxes.allSatisfy {

            $0.west >= -180
            && $0.east <= 180
            && $0.west < $0.east
        })
    }

    func testPolarRegion() throws {

        let boxes = try BoundingBoxCalculator.calculate(
            latitude: 89.8,
            longitude: 0,
            radiusKm: 100
        )

        let box = try XCTUnwrap(boxes.first)

        XCTAssertEqual(box.north, 90)

        XCTAssertEqual(box.west, -180)

        XCTAssertEqual(box.east, 180)
    }

    func testInvalidCoordinates() {

        XCTAssertThrowsError(

            try BoundingBoxCalculator.calculate(
                latitude: 95,
                longitude: 0,
                radiusKm: 100
            )
        )
    }

    func testInvalidRadius() {

        XCTAssertThrowsError(

            try BoundingBoxCalculator.calculate(
                latitude: 48,
                longitude: 2,
                radiusKm: -100
            )
        )
    }
}
