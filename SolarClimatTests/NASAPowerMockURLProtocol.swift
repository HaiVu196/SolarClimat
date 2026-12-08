//
//  NASAPowerMockURLProtocol.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//


import Foundation

final class NASAPowerMockURLProtocol: URLProtocol {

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
                    "T2M": {
                        "198101": 2.52,
                        "198102": 1.58,
                        "198113": 9.75,
                        "198213": 10.22,
                        "198313": 10.07
                    }
                }
            },
            "header": {
                "fill_value": -999
            }
        }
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
