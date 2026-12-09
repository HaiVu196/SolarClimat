//
//  FireQueryPlannerTests.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation
import XCTest

@testable import SolarClimat

final class FireQueryPlannerTests: XCTestCase {

    private func date(
        _ value: String
    ) throws -> Date {

        try XCTUnwrap(FIRMSDate.parse(value))
    }

    private func availability(
        source: FireSource,
        from start: String,
        to end: String
    ) throws -> FireDataAvailability {

        FireDataAvailability(
            source: source,
            minDate: try date(start),
            maxDate: try date(end)
        )
    }

    // MARK: - Été complet

    func testSummerPeriod() throws {

        let available = [

            try availability(
                source: .sp,
                from: "2026-01-01",
                to: "2026-09-30"
            )
        ]

        let queries = try FireQueryPlanner.plan(

            startDate: date("2026-07-01"),

            endDate: date("2026-08-31"),

            availability: available
        )

        XCTAssertEqual(queries.count, 13)

        XCTAssertEqual(

            queries.map(\.dayCount).reduce(0, +),

            62
        )

        XCTAssertEqual(queries.last?.dayCount, 2)

        XCTAssertTrue(queries.allSatisfy {

            $0.dayCount <= 5 && $0.dayCount >= 1
        })
    }

    // MARK: - Une seule journée

    func testSingleDay() throws {

        let available = [

            try availability(
                source: .nrt,
                from: "2026-12-01",
                to: "2026-12-31"
            )
        ]

        let queries = try FireQueryPlanner.plan(

            startDate: date("2026-12-09"),

            endDate: date("2026-12-09"),

            availability: available
        )

        XCTAssertEqual(queries.count, 1)

        XCTAssertEqual(queries.first?.dayCount, 1)

        XCTAssertEqual(queries.first?.source, .nrt)
    }

    // MARK: - Transition SP vers NRT

    func testSourceTransition() throws {

        let available = [

            try availability(
                source: .sp,
                from: "2026-01-01",
                to: "2026-07-09"
            ),

            try availability(
                source: .nrt,
                from: "2026-07-10",
                to: "2026-12-31"
            )
        ]

        let queries = try FireQueryPlanner.plan(

            startDate: date("2026-07-01"),

            endDate: date("2026-07-16"),

            availability: available
        )

        XCTAssertEqual(

            queries.map(\.dayCount),

            [5, 4, 5, 2]
        )

        XCTAssertEqual(

            queries.map(\.source),

            [.sp, .sp, .nrt, .nrt]
        )

        XCTAssertEqual(

            queries.map {
                FIRMSDate.format($0.startDate)
            },

            [
                "2026-07-01",
                "2026-07-06",
                "2026-07-10",
                "2026-07-15"
            ]
        )
    }

    // MARK: - Priorité SP

    func testStandardProcessingPriority() throws {

        let available = [

            try availability(
                source: .nrt,
                from: "2026-07-01",
                to: "2026-07-31"
            ),

            try availability(
                source: .sp,
                from: "2026-01-01",
                to: "2026-07-31"
            )
        ]

        let queries = try FireQueryPlanner.plan(

            startDate: date("2026-07-10"),

            endDate: date("2026-07-15"),

            availability: available
        )

        XCTAssertTrue(queries.allSatisfy {

            $0.source == .sp
        })
    }

    // MARK: - Date indisponible

    func testUnavailableDate() throws {

        let available = [

            try availability(
                source: .sp,
                from: "2026-07-01",
                to: "2026-07-05"
            ),

            try availability(
                source: .nrt,
                from: "2026-07-07",
                to: "2026-07-31"
            )
        ]

        XCTAssertThrowsError(

            try FireQueryPlanner.plan(

                startDate: date("2026-07-01"),

                endDate: date("2026-07-10"),

                availability: available
            )
        )
    }

    // MARK: - Période inversée

    func testInvalidPeriod() throws {

        XCTAssertThrowsError(

            try FireQueryPlanner.plan(

                startDate: date("2026-08-01"),

                endDate: date("2026-07-01"),

                availability: []
            )
        )
    }

    // MARK: - Période trop longue

    func testPeriodTooLong() throws {

        XCTAssertThrowsError(

            try FireQueryPlanner.plan(

                startDate: date("2025-01-01"),

                endDate: date("2026-12-31"),

                availability: []
            )
        )
    }
}
