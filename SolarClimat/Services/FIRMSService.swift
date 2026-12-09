//
//  FIRMSService.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation

@MainActor
final class FIRMSService {

    private let session: URLSession

    private let mapKey: String?

    private let baseURL =
        "https://firms.modaps.eosdis.nasa.gov/api"

    private let maximumConcurrentRequests = 3

    init(
        session: URLSession = .shared,
        mapKey: String? = nil
    ) {

        self.session = session

        self.mapKey =
            mapKey ?? APIConfiguration.firmsMapKey
    }

    // MARK: - Erreurs

    enum ServiceError: LocalizedError {

        case missingAPIKey
        case invalidURL
        case invalidResponse
        case httpError(Int)
        case invalidEncoding
        case networkError
        case invalidDayCount

        var errorDescription: String? {

            switch self {

            case .missingAPIKey:
                return "La clé NASA FIRMS MAP_KEY est manquante ou invalide."

            case .invalidURL:
                return "Impossible de construire la requête FIRMS."

            case .invalidResponse:
                return "Réponse invalide du serveur NASA FIRMS."

            case .httpError(let code):
                return "Erreur NASA FIRMS (HTTP \(code))."

            case .invalidEncoding:
                return "Impossible de lire le fichier CSV FIRMS."

            case .networkError:
                return "Impossible de contacter NASA FIRMS. Vérifiez votre connexion."

            case .invalidDayCount:
                return "Une requête FIRMS doit couvrir entre 1 et 5 jours."
            }
        }
    }

    // MARK: - Vérification de la clé

    private func requiredMapKey() throws -> String {

        guard let key = mapKey,

              !key.isEmpty,

              key.range(
                of: "^[A-Za-z0-9_-]+$",
                options: .regularExpression
              ) != nil else {

            throw ServiceError.missingAPIKey
        }

        return key
    }

    // MARK: - Téléchargement CSV

    private func downloadCSV(
        from url: URL
    ) async throws -> String {

        let request = URLRequest(

            url: url,

            cachePolicy: .reloadIgnoringLocalCacheData,

            timeoutInterval: 60
        )

        let data: Data

        let response: URLResponse

        do {

            (data, response) =
                try await session.data(for: request)

        } catch {

            try Task.checkCancellation()

            // Ne pas exposer l'URL contenant la MAP_KEY

            throw ServiceError.networkError
        }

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

        guard let csv = String(
            data: data,
            encoding: .utf8
        ) else {

            throw ServiceError.invalidEncoding
        }

        return csv
    }

    // MARK: - Disponibilité SP / NRT

    func fetchAvailability()
        async throws -> [FireDataAvailability] {

        let key = try requiredMapKey()

        guard let url = URL(

            string:
                "\(baseURL)/data_availability/csv/\(key)/ALL"

        ) else {

            throw ServiceError.invalidURL
        }

        let csv = try await downloadCSV(
            from: url
        )

        return try FIRMSCSVParser
            .parseAvailability(csv)
    }

    // MARK: - Requête Area individuelle

    func fetchDetections(
        query: FireQuery,
        boundingBox: BoundingBox
    ) async throws -> [FireDetection] {

        let key = try requiredMapKey()

        guard (1...5).contains(
            query.dayCount
        ) else {

            throw ServiceError.invalidDayCount
        }

        let date = FIRMSDate.format(
            query.startDate
        )

        let source = query.source.rawValue

        let area = boundingBox.apiValue

        let urlString =
            "\(baseURL)/area/csv/\(key)/\(source)/\(area)/\(query.dayCount)/\(date)"

        guard let url = URL(
            string: urlString
        ) else {

            throw ServiceError.invalidURL
        }

        let csv = try await downloadCSV(
            from: url
        )

        return try FIRMSCSVParser.parseDetections(

            csv,

            source: query.source
        )
    }

    // MARK: - Travail à effectuer

    private struct RequestJob: Sendable {

        let query: FireQuery

        let boundingBox: BoundingBox
    }

    // MARK: - Recherche complète

    func search(
        for place: Place,
        radiusKm: Double,
        startDate: Date,
        endDate: Date
    ) async throws -> FireSearchResult {

        _ = try requiredMapKey()

        // 1. Construire les rectangles

        let boundingBoxes =
            try BoundingBoxCalculator.calculate(

                latitude: place.latitude,

                longitude: place.longitude,

                radiusKm: radiusKm
            )

        // 2. Vérifier la disponibilité

        let availability =
            try await fetchAvailability()

        try Task.checkCancellation()

        // 3. Planifier les requêtes

        let queries = try FireQueryPlanner.plan(

            startDate: startDate,

            endDate: endDate,

            availability: availability
        )

        // 4. Construire tous les travaux

        let jobs = boundingBoxes.flatMap { box in

            queries.map { query in

                RequestJob(

                    query: query,

                    boundingBox: box
                )
            }
        }

        // 5. Télécharger les données par groupes

        var detections: [FireDetection] = []

        for startIndex in stride(

            from: 0,

            to: jobs.count,

            by: maximumConcurrentRequests

        ) {

            try Task.checkCancellation()

            let endIndex = min(

                startIndex + maximumConcurrentRequests,

                jobs.count
            )

            let batch = Array(
                jobs[startIndex..<endIndex]
            )

            let batchDetections =
                try await fetchBatch(batch)

            detections.append(
                contentsOf: batchDetections
            )
        }

        try Task.checkCancellation()

        // 6. Trier chronologiquement

        detections.sort { first, second in

            if first.acquisitionDate
                == second.acquisitionDate {

                return first.acquisitionTime
                    < second.acquisitionTime
            }

            return first.acquisitionDate
                < second.acquisitionDate
        }

        // 7. Retourner le résultat

        return FireSearchResult(

            detections: detections,

            boundingBoxes: boundingBoxes,

            queries: queries
        )
    }

    // MARK: - Requêtes parallèles

    private func fetchBatch(
        _ jobs: [RequestJob]
    ) async throws -> [FireDetection] {

        try await withThrowingTaskGroup(

            of: [FireDetection].self

        ) { group in

            for job in jobs {

                group.addTask {

                    try await self.fetchDetections(

                        query: job.query,

                        boundingBox: job.boundingBox
                    )
                }
            }

            var detections: [FireDetection] = []

            for try await result in group {

                detections.append(
                    contentsOf: result
                )
            }

            return detections
        }
    }
}
