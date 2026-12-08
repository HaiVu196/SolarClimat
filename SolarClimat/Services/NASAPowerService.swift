//
//  NASAPowerService.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//


import Foundation

@MainActor
final class NASAPowerService {

    private let session: URLSession

    init(session: URLSession = .shared) {

        self.session = session
    }

    // MARK: - Erreurs

    enum ServiceError: LocalizedError {

        case invalidURL
        case invalidPeriod
        case invalidResponse
        case httpError(Int)
        case missingData
        case missingYear(Int)

        var errorDescription: String? {

            switch self {

            case .invalidURL:
                return "Adresse de l’API invalide."

            case .invalidPeriod:
                return "La période demandée est invalide."

            case .invalidResponse:
                return "Réponse invalide du serveur NASA."

            case .httpError(let code):
                return "Erreur du serveur NASA (HTTP \(code))."

            case .missingData:
                return "Aucune donnée de température disponible."

            case .missingYear(let year):
                return "Données indisponibles pour l’année \(year)."
            }
        }
    }

    // MARK: - Températures annuelles

    func fetchAnnualTemperatures(
        for place: Place,
        startYear: Int = 1981,
        endYear: Int = Calendar(identifier: .gregorian)
            .component(.year, from: Date()) - 1
    ) async throws -> [YearTemperature] {

        // 1. Vérification de la période

        guard startYear >= 1981,
              endYear >= startYear else {

            throw ServiceError.invalidPeriod
        }

        // 2. Construction de l’URL

        var components = URLComponents(
            string: "https://power.larc.nasa.gov/api/temporal/monthly/point"
        )

        components?.queryItems = [

            URLQueryItem(
                name: "parameters",
                value: "T2M"
            ),

            URLQueryItem(
                name: "community",
                value: "RE"
            ),

            URLQueryItem(
                name: "latitude",
                value: String(place.latitude)
            ),

            URLQueryItem(
                name: "longitude",
                value: String(place.longitude)
            ),

            URLQueryItem(
                name: "start",
                value: String(startYear)
            ),

            URLQueryItem(
                name: "end",
                value: String(endYear)
            ),

            URLQueryItem(
                name: "format",
                value: "JSON"
            )
        ]

        guard let url = components?.url else {
            throw ServiceError.invalidURL
        }

        // 3. Appel réseau asynchrone

        let (data, response) = try await session.data(
            from: url
        )

        // 4. Vérification de la réponse HTTP

        guard let httpResponse =
                response as? HTTPURLResponse else {

            throw ServiceError.invalidResponse
        }

        guard (200...299).contains(
            httpResponse.statusCode
        ) else {

            throw ServiceError.httpError(
                httpResponse.statusCode
            )
        }

        // 5. Décodage JSON

        let result = try JSONDecoder().decode(
            NASAPowerResponse.self,
            from: data
        )

        guard let values =
                result.properties.parameter["T2M"],
              !values.isEmpty else {

            throw ServiceError.missingData
        }

        // 6. Extraction des températures annuelles

        var temperatures: [YearTemperature] = []

        for year in startYear...endYear {

            let key = "\(year)13"

            guard let temperature = values[key],
                  temperature != result.header.fillValue,
                  temperature.isFinite else {

                throw ServiceError.missingYear(year)
            }

            temperatures.append(
                YearTemperature(
                    year: year,
                    temperature: temperature
                )
            )
        }

        return temperatures
    }
}
