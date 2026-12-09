//
//  PVGISService.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation

@MainActor
final class PVGISService {

    private let session: URLSession

    init(session: URLSession = .shared) {

        self.session = session
    }

    enum ServiceError: LocalizedError {

        case invalidParameters
        case invalidURL
        case invalidResponse
        case httpError(Int)
        case invalidData

        var errorDescription: String? {

            switch self {

            case .invalidParameters:

                return "Les paramètres photovoltaïques sont invalides."

            case .invalidURL:

                return "Impossible de construire la requête PVGIS."

            case .invalidResponse:

                return "Réponse invalide du serveur PVGIS."

            case .httpError(let code):

                return "Erreur PVGIS (HTTP \(code)). La localisation peut être hors de la zone couverte."

            case .invalidData:

                return "Les données photovoltaïques reçues sont incomplètes ou invalides."
            }
        }
    }

    // MARK: - Requête PVGIS

    func fetchProduction(
        for place: Place,
        installedPower: Double,
        settings: PVGISSettings
    ) async throws -> PVGISResult {

        guard installedPower.isFinite,

              installedPower > 0,

              (0...90).contains(settings.inclination),

              (0...30).contains(settings.systemLoss),

              (-90...90).contains(place.latitude),

              (-180...180).contains(place.longitude) else {

            throw ServiceError.invalidParameters
        }

        var components = URLComponents(

            string:
                "https://re.jrc.ec.europa.eu/api/v5_3/PVcalc"
        )

        components?.queryItems = [

            URLQueryItem(
                name: "lat",
                value: String(place.latitude)
            ),

            URLQueryItem(
                name: "lon",
                value: String(place.longitude)
            ),

            URLQueryItem(
                name: "peakpower",
                value: String(installedPower)
            ),

            URLQueryItem(
                name: "loss",
                value: String(settings.systemLoss)
            ),

            URLQueryItem(
                name: "angle",
                value: String(settings.inclination)
            ),

            URLQueryItem(
                name: "aspect",
                value: String(
                    settings.orientation.rawValue
                )
            ),

            URLQueryItem(
                name: "pvtechchoice",
                value: "crystSi"
            ),

            URLQueryItem(
                name: "mountingplace",
                value: "free"
            ),

            URLQueryItem(
                name: "fixed",
                value: "1"
            ),

            URLQueryItem(
                name: "usehorizon",
                value: "1"
            ),

            URLQueryItem(
                name: "outputformat",
                value: "json"
            )
        ]

        guard let url = components?.url else {

            throw ServiceError.invalidURL
        }

        let request = URLRequest(

            url: url,

            cachePolicy: .reloadIgnoringLocalCacheData,

            timeoutInterval: 60
        )

        let (data, response) =
            try await session.data(for: request)

        try Task.checkCancellation()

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

        let decoded: PVGISResponse

        do {

            decoded = try JSONDecoder().decode(

                PVGISResponse.self,

                from: data
            )

        } catch {

            throw ServiceError.invalidData
        }

        // MARK: - Validation des résultats

        let months = decoded.outputs.monthly.fixed
            .sorted {
                $0.month < $1.month
            }

        let annual = decoded.outputs.totals.fixed

        guard months.map(\.month) == Array(1...12),

              months.allSatisfy({

                  $0.production.isFinite

                  && $0.production >= 0

                  && $0.irradiation.isFinite

                  && $0.irradiation >= 0
              }),

              annual.production.isFinite,

              annual.production >= 0,

              annual.irradiation.isFinite,

              annual.irradiation >= 0 else {

            throw ServiceError.invalidData
        }

        let monthlyProductions = months.map { item in

            MonthlySolarProduction(

                month: item.month,

                irradiation: item.irradiation,

                production: item.production
            )
        }

        let meteoData = decoded.inputs?.meteoData

        return PVGISResult(

            installedPower: installedPower,

            settings: settings,

            annualProduction: annual.production,

            annualIrradiation: annual.irradiation,

            monthlyProductions: monthlyProductions,

            radiationDatabase:
                meteoData?.radiationDatabase,

            startYear: meteoData?.startYear,

            endYear: meteoData?.endYear
        )
    }
}
