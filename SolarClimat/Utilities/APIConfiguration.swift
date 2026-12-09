//
//  APIConfiguration.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation

enum APIConfiguration {

    static var firmsMapKey: String? {

        guard let value = Bundle.main
            .object(
                forInfoDictionaryKey: "FIRMS_MAP_KEY"
            ) as? String else {

            return nil
        }

        let key = value.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !key.isEmpty,

              key != "YOUR_MAP_KEY",

              key != "YOUR_REAL_MAP_KEY",

              !key.hasPrefix("$(") else {

            return nil
        }

        return key
    }
}
