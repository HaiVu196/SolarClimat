//
//  FIRMSServiceTests.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation
import XCTest

@testable import SolarClimat

private final class FIRMSMockURLProtocol: URLProtocol {

    override class func canInit(
        with request: URLRequest
    ) -> Bool {

        true
    }

    override class func canonicalRequest(
        for request: URLRequest
    ) -> URLRequest {

        request
    }

    override func startLoading() {

        guard let url = request.url else {

            client?.urlProtocol(
                self,
                didFailWithError: URLError(.badURL)
            )

            return
        }

        let path = url.pathComponents

        let csv: String

        let statusCode: Int

        if url.path.contains("/data_availability/csv/TEST_KEY/") {

            csv = """
            data_id,min_date,max_date
            VIIRS_NOAA20_SP,2025-01-01,2026-07-31
            VIIRS_NOAA20_NRT,2026-08-01,2026-12-09
            """

            statusCode = 200

        } else if path.count == 9,

                  path[2] == "area",

                  path[4] == "TEST_KEY",

                  path[5] == "VIIRS_NOAA20_SP",

                  (
                    (path[7] == "5" && path[8] == "2026-07-01")
                    ||
                    (path[7] == "2" && path[8] == "2026-07-06")
                  ) {

            let date = path[8]

            csv = """
            latitude,longitude,acq_date,acq_time,satellite,confidence,frp,daynight
            44.8378,-0.5792,\(date),631,N20,n,18.6,D
            """

            statusCode = 200

        } else {

            csv = "Unexpected request"

            statusCode = 400
        }

        guard let response = HTTPURLResponse(

            url: url,

            statusCode: statusCode,

            httpVersion: nil,

            headerFields: [
                "Content-Type": "text/csv"
            ]

        ) else {

            client?.urlProtocol(
                self,
                didFailWithError:
                    URLError(.badServerResponse)
            )

            return
        }

        client?.urlProtocol(

            self,

            didReceive: response,

            cacheStoragePolicy: .notAllowed
        )

        client?.urlProtocol(

            self,

            didLoad: Data(csv.utf8)
        )

        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

// MARK: - Tests

final class FIRMSServiceTests: XCTestCase {

    private func makeSession() -> URLSession {

        let configuration =
            URLSessionConfiguration.ephemeral

        configuration.protocolClasses = [

            FIRMSMockURLProtocol.self
        ]

        return URLSession(
            configuration: configuration
        )
    }

    // MARK: - Disponibilité

    @MainActor
    func testFetchAvailability() async throws {

        let session = makeSession()

        defer {

            session.invalidateAndCancel()
        }

        let service = FIRMSService(

            session: session,

            mapKey: "TEST_KEY"
        )

        let result =
            try await service.fetchAvailability()

        XCTAssertEqual(result.count, 2)

        XCTAssertEqual(result.first?.source, .sp)

        XCTAssertEqual(result.last?.source, .nrt)
    }

    // MARK: - Recherche complète

    @MainActor
    func testSearchMultipleQueries() async throws {

        let session = makeSession()

        defer {

            session.invalidateAndCancel()
        }

        let service = FIRMSService(

            session: session,

            mapKey: "TEST_KEY"
        )

        let place = Place(

            name: "Bordeaux",

            displayName: "Bordeaux, France",

            latitude: 44.8378,

            longitude: -0.5792
        )

        let start = try XCTUnwrap(

            FIRMSDate.parse("2026-07-01")
        )

        let end = try XCTUnwrap(

            FIRMSDate.parse("2026-07-07")
        )

        let result = try await service.search(

            for: place,

            radiusKm: 100,

            startDate: start,

            endDate: end
        )

        XCTAssertEqual(
            result.boundingBoxes.count,
            1
        )

        XCTAssertEqual(result.queries.count, 2)

        XCTAssertEqual(result.requestCount, 2)

        XCTAssertEqual(result.detections.count, 2)

        XCTAssertEqual(
            result.queries.map(\.dayCount),
            [5, 2]
        )

        XCTAssertEqual(

            result.detections.map {
                FIRMSDate.format($0.acquisitionDate)
            },

            ["2026-07-01", "2026-07-06"]
        )
    }
}
