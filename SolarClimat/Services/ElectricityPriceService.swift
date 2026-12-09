//
//  ElectricityPriceService.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation

@MainActor
final class ElectricityPriceService {

    private let session: URLSession

    init(session: URLSession = .shared) {

        self.session = session
    }

    enum ServiceError: LocalizedError {

        case invalidURL
        case invalidResponse
        case httpError(Int)
        case invalidEncoding

        var errorDescription: String? {

            switch self {

            case .invalidURL:
                return "Adresse du fichier CRE invalide."

            case .invalidResponse:
                return "Réponse invalide du serveur CRE."

            case .httpError(let code):
                return "Erreur du serveur CRE (HTTP \(code))."

            case .invalidEncoding:
                return "Impossible de lire le fichier CSV."
            }
        }
    }

    // MARK: - Tarif réglementé Option Base

    func fetchCurrentTariff(

        subscribedPower: Int = 6,

        on date: Date = Date()

    ) async throws -> ElectricityTariff {

        guard let url = URL(

            string: "https://www.cre.fr/fileadmin/Documents/Open_data/Marches_de_detail/Option_Base.csv"

        ) else {

            throw ServiceError.invalidURL
        }

        let (data, response) = try await session.data(
            from: url
        )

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

        guard let csv = String(
            data: data,
            encoding: .utf8
        ) else {

            throw ServiceError.invalidEncoding
        }

        let tariffs = try ElectricityTariffParser.parse(
            csv
        )

        return try ElectricityTariffParser.currentTariff(

            from: tariffs,

            subscribedPower: subscribedPower,

            on: date
        )
    }
}
