//
//  ElectricityPriceServiceTests.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation
import XCTest

@testable import SolarClimat

private final class ElectricityMockURLProtocol: URLProtocol {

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

        let csv = """
        DATE_DEBUT;DATE_FIN;P_SOUSCRITE;PART_FIXE_HT;PART_FIXE_TTC;PART_VARIABLE_HT;PART_VARIABLE_TTC
        01/02/2026;31/07/2026;6;141,6;188,2;0,1308;0,1940
        01/08/2026;;6;143,28;190,81;0,1361;0,2001
        """

        guard let url = request.url,

              let response = HTTPURLResponse(
                url: url,
                statusCode: 200,
                httpVersion: nil,
                headerFields: [
                    "Content-Type": "text/csv"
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
            didLoad: Data(csv.utf8)
        )

        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}

final class ElectricityPriceServiceTests: XCTestCase {

    @MainActor
    func testFetchCurrentTariff() async throws {

        let configuration =
            URLSessionConfiguration.ephemeral

        configuration.protocolClasses = [
            ElectricityMockURLProtocol.self
        ]

        let session = URLSession(
            configuration: configuration
        )

        defer {
            session.invalidateAndCancel()
        }

        let service = ElectricityPriceService(
            session: session
        )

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

        let date = try XCTUnwrap(
            formatter.date(from: "09/12/2026")
        )

        let tariff = try await service.fetchCurrentTariff(

            subscribedPower: 6,

            on: date
        )

        XCTAssertEqual(
            tariff.subscribedPower,
            6
        )

        XCTAssertEqual(
            tariff.pricePerKWh,
            0.2001,
            accuracy: 0.00001
        )

        XCTAssertNil(tariff.endDate)
    }
}
