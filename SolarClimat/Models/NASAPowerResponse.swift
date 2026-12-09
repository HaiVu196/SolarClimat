//
//  NASAPowerResponse.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//



import Foundation

struct NASAPowerResponse: Codable {

    let properties: Properties

    let header: Header

    struct Properties: Codable {

        let parameter: [String: [String: Double]]
    }

    struct Header: Codable {

        let fillValue: Double

        let range: String?

        enum CodingKeys: String, CodingKey {

            case fillValue = "fill_value"

            case range
        }
    }
}

