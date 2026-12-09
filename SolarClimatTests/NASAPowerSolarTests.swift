//
//  NASAPowerSolarTests.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation
import XCTest

@testable import SolarClimat

private final class SolarMockURLProtocol: URLProtocol {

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

        let json = """
        {
            "properties": {
                "parameter": {
                    "ALLSKY_SFC_SW_DWN": {
                        "JAN": 0.9631,
                        "FEB": 1.7741,
                        "MAR": 3.013,
                        "APR": 4.5415,
                        "MAY": 5.245,
                        "JUN": 5.8135,
                        "JUL": 5.6314,
                        "AUG": 4.8055,
                        "SEP": 3.7361,
                        "OCT": 2.2075,
                        "NOV": 1.169,
                        "DEC": 0.8011,
                        "ANN": 3.3146
                    }
                }
            },
            "header": {
                "fill_value": -999,
                "range": "January 2001 - December 2025"
            }
        }
        """

        guard let url = request.url,

              let response = HTTPURLResponse(
                url: url,
                statusCode: 200,
                httpVersion: nil,
                headerFields: [
                    "Content-Type": "application/json"
                ]
              ) else {

            client?.urlProtocol(
                self,
                didFailWithError: URLError(.badServerResponse)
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
            didLoad: Data(json.utf8)
        )

        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

// MARK: - Tests

final class NASAPowerSolarTests: XCTestCase {

    @MainActor
    func testFetchMonthlyIrradiation() async throws {

        let configuration =
            URLSessionConfiguration.ephemeral

        configuration.protocolClasses = [
            SolarMockURLProtocol.self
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

        let resource =
            try await service.fetchMonthlyIrradiation(
                for: place
            )

        XCTAssertEqual(
            resource.months.count,
            12
        )

        XCTAssertEqual(
            resource.months.map(\.month),
            Array(1...12)
        )

        XCTAssertEqual(
            resource.months[0].dailyIrradiation,
            0.9631,
            accuracy: 0.0001
        )

        XCTAssertEqual(
            resource.months[5].dailyIrradiation,
            5.8135,
            accuracy: 0.0001
        )

        XCTAssertEqual(
            resource.months[11].dailyIrradiation,
            0.8011,
            accuracy: 0.0001
        )

        XCTAssertEqual(
            resource.period,
            "January 2001 - December 2025"
        )
    }
}
