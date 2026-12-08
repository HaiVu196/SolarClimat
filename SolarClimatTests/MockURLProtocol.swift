//
//  MockURLProtocol.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//


import Foundation

final class MockURLProtocol: URLProtocol {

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
        [
            {
                "name": "Paris",
                "display_name": "Paris, Île-de-France, France",
                "lat": "48.8566",
                "lon": "2.3522"
            }
        ]
        """

        let data = Data(json.utf8)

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

        client?.urlProtocol(self, didLoad: data)

        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}
}
