//
//  NominatimServiceTests.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//


import Foundation
import XCTest

@testable import SolarClimat

final class NominatimServiceTests: XCTestCase {

    @MainActor
    func testSearchReturnsParis() async throws {

        let configuration =
            URLSessionConfiguration.ephemeral

        configuration.protocolClasses = [
            MockURLProtocol.self
        ]

        let session = URLSession(
            configuration: configuration
        )

        defer {
            session.invalidateAndCancel()
        }

        let service = NominatimService(
            session: session
        )

        let places = try await service.search(
            query: "Paris"
        )

        XCTAssertEqual(places.count, 1)

        let place = try XCTUnwrap(places.first)

        XCTAssertEqual(place.name, "Paris")

        XCTAssertEqual(
            place.latitude,
            48.8566,
            accuracy: 0.0001
        )

        XCTAssertEqual(
            place.longitude,
            2.3522,
            accuracy: 0.0001
        )
    }
}
