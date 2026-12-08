//
//  NASAPowerServiceTests.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//


import Foundation
import XCTest

@testable import SolarClimat

final class NASAPowerServiceTests: XCTestCase {

    @MainActor
    func testFetchAnnualTemperatures() async throws {

        let configuration =
            URLSessionConfiguration.ephemeral

        configuration.protocolClasses = [
            NASAPowerMockURLProtocol.self
        ]

        let session = URLSession(
            configuration: configuration
        )

        defer {
            session.invalidateAndCancel()
        }

        let service = NASAPowerService(
            session: session
        )

        let place = Place(
            name: "Paris",
            displayName: "Paris, France",
            latitude: 48.8566,
            longitude: 2.3522
        )

        let temperatures =
            try await service.fetchAnnualTemperatures(
                for: place,
                startYear: 1981,
                endYear: 1983
            )

        XCTAssertEqual(temperatures.count, 3)

        XCTAssertEqual(
            temperatures.map(\.year),
            [1981, 1982, 1983]
        )

        XCTAssertEqual(
            temperatures[0].temperature,
            9.75,
            accuracy: 0.001
        )

        XCTAssertEqual(
            temperatures[1].temperature,
            10.22,
            accuracy: 0.001
        )

        XCTAssertEqual(
            temperatures[2].temperature,
            10.07,
            accuracy: 0.001
        )
    }
}
