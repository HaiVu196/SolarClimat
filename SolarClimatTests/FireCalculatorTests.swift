//
//  FireCalculatorTests.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation
import XCTest

@testable import SolarClimat

final class FireCalculatorTests: XCTestCase {

    private func date(
        _ value: String
    ) throws -> Date {

        try XCTUnwrap(
            FIRMSDate.parse(value)
        )
    }

    private func makeDetection(
        day: String,
        time: String = "12:00",
        frp: Double?,
        confidence: String = "n"
    ) throws -> FireDetection {

        FireDetection(

            latitude: 44.8378,

            longitude: -0.5792,

            acquisitionDate: try date(day),

            acquisitionTime: time,

            satellite: "N20",

            confidence: confidence,

            frp: frp,

            dayNight: "D",

            source: .sp
        )
    }

    private func sampleDetections()
        throws -> [FireDetection] {

        [

            try makeDetection(
                day: "2026-07-01",
                frp: 12.5
            ),

            try makeDetection(
                day: "2026-07-01",
                frp: 18.6
            ),

            try makeDetection(
                day: "2026-07-02",
                frp: 8.2,
                confidence: "l"
            ),

            try makeDetection(
                day: "2026-07-04",
                frp: 32.4,
                confidence: "h"
            ),

            try makeDetection(
                day: "2026-07-04",
                frp: 54.2,
                confidence: "h"
            ),

            try makeDetection(
                day: "2026-07-04",
                frp: 21.3
            )
        ]
    }

    private func calculateSample()
        throws -> FireStatistics {

        try FireCalculator.calculate(

            detections: sampleDetections(),

            startDate: date("2026-07-01"),

            endDate: date("2026-07-05")
        )
    }

    // MARK: - Nombre total

    func testTotalDetections() throws {

        let result = try calculateSample()

        XCTAssertEqual(
            result.totalDetections,
            6
        )
    }

    // MARK: - Détections par jour

    func testDailyCounts() throws {

        let result = try calculateSample()

        XCTAssertEqual(

            result.dailyCounts.map(\.count),

            [2, 1, 0, 3, 0]
        )

        XCTAssertEqual(result.totalDays, 5)

        XCTAssertEqual(result.activeDays, 3)
    }

    // MARK: - Jour le plus actif

    func testMostActiveDay() throws {

        let result = try calculateSample()

        let day = try XCTUnwrap(
            result.mostActiveDay
        )

        XCTAssertEqual(day.count, 3)

        XCTAssertEqual(

            FIRMSDate.format(day.date),

            "2026-07-04"
        )
    }

    // MARK: - Puissance radiative maximale

    func testMaximumFRP() throws {

        let result = try calculateSample()

        XCTAssertEqual(

            try XCTUnwrap(result.maximumFRP),

            54.2,

            accuracy: 0.001
        )
    }

    // MARK: - Confiance

    func testConfidenceCounts() throws {

        let result = try calculateSample()

        let low = try XCTUnwrap(

            result.confidenceCounts.first {
                $0.level == .low
            }
        )

        let nominal = try XCTUnwrap(

            result.confidenceCounts.first {
                $0.level == .nominal
            }
        )

        let high = try XCTUnwrap(

            result.confidenceCounts.first {
                $0.level == .high
            }
        )

        XCTAssertEqual(low.count, 1)

        XCTAssertEqual(nominal.count, 3)

        XCTAssertEqual(high.count, 2)

        XCTAssertEqual(
            nominal.fraction,
            0.5,
            accuracy: 0.001
        )
    }

    // MARK: - Aucune détection

    func testEmptyDetections() throws {

        let result = try FireCalculator.calculate(

            detections: [],

            startDate: date("2026-07-01"),

            endDate: date("2026-07-05")
        )

        XCTAssertEqual(result.totalDetections, 0)

        XCTAssertEqual(result.activeDays, 0)

        XCTAssertNil(result.mostActiveDay)

        XCTAssertNil(result.maximumFRP)

        XCTAssertEqual(
            result.dailyCounts.map(\.count),
            [0, 0, 0, 0, 0]
        )
    }

    // MARK: - FRP manquante

    func testMissingFRP() throws {

        let detections = [

            try makeDetection(
                day: "2026-07-01",
                frp: nil
            )
        ]

        let result = try FireCalculator.calculate(

            detections: detections,

            startDate: date("2026-07-01"),

            endDate: date("2026-07-01")
        )

        XCTAssertEqual(result.totalDetections, 1)

        XCTAssertNil(result.maximumFRP)
    }

    // MARK: - Période invalide

    func testInvalidPeriod() throws {

        XCTAssertThrowsError(

            try FireCalculator.calculate(

                detections: [],

                startDate: date("2026-07-05"),

                endDate: date("2026-07-01")
            )
        )
    }

    // MARK: - Détection hors période

    func testDetectionOutsidePeriod() throws {

        let detections = [

            try makeDetection(
                day: "2026-07-10",
                frp: 20
            )
        ]

        XCTAssertThrowsError(

            try FireCalculator.calculate(

                detections: detections,

                startDate: date("2026-07-01"),

                endDate: date("2026-07-05")
            )
        )
    }
    
    func testMapSampleKeepsStrongestDetection() throws {

        let detections = try sampleDetections()

        let statistics = try FireCalculator.calculate(

            detections: detections,

            startDate: date("2026-07-01"),

            endDate: date("2026-07-05")
        )

        let strongest = try XCTUnwrap(
            statistics.strongestDetection
        )

        let sample = FireCalculator.mapSample(

            from: detections,

            strongest: strongest,

            limit: 3
        )

        XCTAssertEqual(sample.count, 3)

        XCTAssertTrue(

            sample.contains {
                $0.id == strongest.id
            }
        )
    }

    func testMapSampleBelowLimit() throws {

        let detections = try sampleDetections()

        let sample = FireCalculator.mapSample(

            from: detections,

            strongest: nil,

            limit: 300
        )

        XCTAssertEqual(
            sample.count,
            detections.count
        )
    }
    
    // MARK: - Filtres de confiance

    func testFilterHighConfidence() throws {

        let detections = try sampleDetections()

        let filtered = FireCalculator.filterDetections(

            detections,

            confidenceLevels: [.high]
        )

        XCTAssertEqual(filtered.count, 2)

        XCTAssertTrue(

            filtered.allSatisfy {
                $0.confidence == "h"
            }
        )
    }

    func testFilterMultipleConfidenceLevels() throws {

        let detections = try sampleDetections()

        let filtered = FireCalculator.filterDetections(

            detections,

            confidenceLevels: [.nominal, .high]
        )

        XCTAssertEqual(filtered.count, 5)
    }

    func testFilterAllConfidenceLevels() throws {

        let detections = try sampleDetections()

        let filtered = FireCalculator.filterDetections(

            detections,

            confidenceLevels:
                Set(FireConfidence.allCases)
        )

        XCTAssertEqual(filtered, detections)
    }

    func testFilterNoConfidenceLevels() throws {

        let detections = try sampleDetections()

        let filtered = FireCalculator.filterDetections(

            detections,

            confidenceLevels: []
        )

        XCTAssertTrue(filtered.isEmpty)
    }

    func testFilteredStatistics() throws {

        let detections = try sampleDetections()

        let filtered = FireCalculator.filterDetections(

            detections,

            confidenceLevels: [.high]
        )

        let statistics = try FireCalculator.calculate(

            detections: filtered,

            startDate: date("2026-07-01"),

            endDate: date("2026-07-05")
        )

        XCTAssertEqual(statistics.totalDetections, 2)

        XCTAssertEqual(statistics.activeDays, 1)

        XCTAssertEqual(

            statistics.dailyCounts.map(\.count),

            [0, 0, 0, 2, 0]
        )

        XCTAssertEqual(

            try XCTUnwrap(statistics.maximumFRP),

            54.2,

            accuracy: 0.001
        )
    }

    func testUnknownConfidence() throws {

        let detection = try makeDetection(

            day: "2026-07-01",

            frp: 10,

            confidence: "?"
        )

        let filtered = FireCalculator.filterDetections(

            [detection],

            confidenceLevels: [.unknown]
        )

        XCTAssertEqual(filtered.count, 1)
    }

}
