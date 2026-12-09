//
//  PVGISServiceTests.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation
import XCTest

@testable import SolarClimat

private final class PVGISMockURLProtocol: URLProtocol {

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

        guard let url = request.url,

              let components = URLComponents(
                url: url,
                resolvingAgainstBaseURL: false
              ),

              let items = components.queryItems,

              url.path == "/api/v5_3/PVcalc",

              items.contains(where: {
                  $0.name == "peakpower"
                  && $0.value == "4.0"
              }),

              items.contains(where: {
                  $0.name == "angle"
                  && $0.value == "30.0"
              }),

              items.contains(where: {
                  $0.name == "aspect"
                  && $0.value == "-90"
              }) else {

            client?.urlProtocol(

                self,

                didFailWithError:
                    URLError(.badURL)
            )

            return
        }

        let months = (1...12).map { month in

            """
            {
                "month": \(month),
                "E_m": 350.0,
                "H(i)_m": 100.0
            }
            """

        }.joined(separator: ",")

        let json = """
        {
            "inputs": {
                "meteo_data": {
                    "radiation_db": "PVGIS-SARAH3",
                    "year_min": 2005,
                    "year_max": 2023
                }
            },
            "outputs": {
                "monthly": {
                    "fixed": [\(months)]
                },
                "totals": {
                    "fixed": {
                        "E_y": 4200.0,
                        "H(i)_y": 1200.0
                    }
                }
            }
        }
        """

        guard let response = HTTPURLResponse(

            url: url,

            statusCode: 200,

            httpVersion: nil,

            headerFields: [
                "Content-Type": "application/json"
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

            didLoad: Data(json.utf8)
        )

        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

final class PVGISServiceTests: XCTestCase {

    @MainActor
    func testFetchProduction() async throws {

        let configuration =
            URLSessionConfiguration.ephemeral

        configuration.protocolClasses = [
            PVGISMockURLProtocol.self
        ]

        let session = URLSession(
            configuration: configuration
        )

        defer {
            session.invalidateAndCancel()
        }

        let service = PVGISService(
            session: session
        )

        let place = Place(

            name: "Paris",

            displayName: "Paris, France",

            latitude: 48.8566,

            longitude: 2.3522
        )

        var settings = PVGISSettings()

        settings.orientation = .east

        let result = try await service.fetchProduction(

            for: place,

            installedPower: 4,

            settings: settings
        )

        XCTAssertEqual(
            result.monthlyProductions.count,
            12
        )

        XCTAssertEqual(

            result.annualProduction,

            4200,

            accuracy: 0.001
        )

        XCTAssertEqual(

            result.annualIrradiation,

            1200,

            accuracy: 0.001
        )

        XCTAssertEqual(

            result.specificYield,

            1050,

            accuracy: 0.001
        )

        XCTAssertEqual(
            result.settings.orientation,
            .east
        )

        XCTAssertEqual(
            result.radiationDatabase,
            "PVGIS-SARAH3"
        )

        XCTAssertEqual(
            result.periodDescription,
            "2005 – 2023"
        )
    }

    func testOrientationValues() {

        XCTAssertEqual(
            RoofOrientation.south.rawValue,
            0
        )

        XCTAssertEqual(
            RoofOrientation.east.rawValue,
            -90
        )

        XCTAssertEqual(
            RoofOrientation.west.rawValue,
            90
        )

        XCTAssertEqual(
            RoofOrientation.north.rawValue,
            180
        )
    }
}
