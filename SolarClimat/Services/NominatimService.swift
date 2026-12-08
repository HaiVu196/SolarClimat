//
//  NominatimService.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//


import Foundation

private struct NominatimResult: Codable {
    let name: String?
    let displayName: String
    let lat: String
    let lon: String

    enum CodingKeys: String, CodingKey {
        case name
        case displayName = "display_name"
        case lat
        case lon
    }
}

enum PlaceSearchError: LocalizedError {
    case tooManyRequests

    var errorDescription: String? {
        "Veuillez patienter avant de relancer la recherche."
    }
}

@MainActor
final class NominatimService {

    static let shared = NominatimService()

    private let session: URLSession
    private var cache: [String: [Place]] = [:]
    private var lastRequest = Date.distantPast
    private var isRequestRunning = false

    init(session: URLSession = .shared) {
        self.session = session
    }

    func search(query: String) async throws -> [Place] {

        let text = query.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !text.isEmpty else { return [] }

        let key = text.lowercased()

        if let cached = cache[key] {
            return cached
        }

        guard !isRequestRunning,
              Date().timeIntervalSince(lastRequest) >= 1
        else {
            throw PlaceSearchError.tooManyRequests
        }

        var components = URLComponents(
            string: "https://nominatim.openstreetmap.org/search"
        )

        components?.queryItems = [
            URLQueryItem(name: "q", value: text),
            URLQueryItem(name: "format", value: "jsonv2"),
            URLQueryItem(name: "limit", value: "10"),
            URLQueryItem(name: "accept-language", value: "fr")
        ]

        guard let url = components?.url else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: url)

        request.setValue(
            "SolarClimat/1.0 (https://github.com/YOUR_USERNAME/SolarClimat)",
            forHTTPHeaderField: "User-Agent"
        )

        isRequestRunning = true
        lastRequest = Date()

        defer {
            isRequestRunning = false
        }

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200..<300).contains(httpResponse.statusCode)
        else {
            throw URLError(.badServerResponse)
        }

        let results = try JSONDecoder().decode(
            [NominatimResult].self,
            from: data
        )

        let places = results.compactMap { result -> Place? in

            guard let latitude = Double(result.lat),
                  let longitude = Double(result.lon)
            else {
                return nil
            }

            return Place(
                name: result.name ?? result.displayName,
                displayName: result.displayName,
                latitude: latitude,
                longitude: longitude
            )
        }

        cache[key] = places

        return places
    }
}
