//
//  PVGISResponse.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation

struct PVGISResponse: Codable {

    let outputs: Outputs

    let inputs: Inputs?

    struct Outputs: Codable {

        let monthly: Monthly

        let totals: Totals
    }

    struct Monthly: Codable {

        let fixed: [MonthlyData]
    }

    struct MonthlyData: Codable {

        let month: Int

        let production: Double

        let irradiation: Double

        enum CodingKeys: String, CodingKey {

            case month

            case production = "E_m"

            case irradiation = "H(i)_m"
        }
    }

    struct Totals: Codable {

        let fixed: AnnualData
    }

    struct AnnualData: Codable {

        let production: Double

        let irradiation: Double

        enum CodingKeys: String, CodingKey {

            case production = "E_y"

            case irradiation = "H(i)_y"
        }
    }

    struct Inputs: Codable {

        let meteoData: MeteoData?

        enum CodingKeys: String, CodingKey {

            case meteoData = "meteo_data"
        }
    }

    struct MeteoData: Codable {

        let radiationDatabase: String?

        let startYear: Int?

        let endYear: Int?

        enum CodingKeys: String, CodingKey {

            case radiationDatabase = "radiation_db"

            case startYear = "year_min"

            case endYear = "year_max"
        }
    }
}
