//
//  LocationViewModel.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//


import Foundation
import CoreLocation
import Observation

@MainActor
@Observable
final class LocationViewModel: NSObject,
                               CLLocationManagerDelegate {

    private let manager = CLLocationManager()
    private let geocoder = ReverseGeocodingService()

    private(set) var place: Place?
    private(set) var isLoading = false
    private(set) var errorMessage: String?
    private(set) var permissionDenied = false

    private var hasRequestedLocation = false

    override init() {
        super.init()

        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }

    // MARK: - Demande de localisation

    
    func requestPosition() {
        errorMessage = nil

        guard !isLoading else { return }

        guard let description = Bundle.main.object(
            forInfoDictionaryKey:
                "NSLocationWhenInUseUsageDescription"
        ) as? String,
        !description.trimmingCharacters(
            in: .whitespacesAndNewlines
        ).isEmpty else {

            isLoading = false

            errorMessage =
                "Configuration GPS manquante dans Info.plist."

            return
        }

        isLoading = true
        errorMessage = nil
        permissionDenied = false
        hasRequestedLocation = false
        place = nil

        checkAuthorization()
    }


    private func checkAuthorization() {

        guard isLoading else { return }

        switch manager.authorizationStatus {

        case .notDetermined:

            manager.requestWhenInUseAuthorization()

        case .authorizedWhenInUse, .authorizedAlways:

            guard !hasRequestedLocation else { return }

            hasRequestedLocation = true

            manager.requestLocation()

        case .denied:

            permissionDenied = true
            isLoading = false

            errorMessage =
                "Autorisez la localisation dans les Réglages."

        case .restricted:

            isLoading = false

            errorMessage =
                "La localisation est restreinte sur cet appareil."

        @unknown default:

            isLoading = false

            errorMessage =
                "Autorisation de localisation inconnue."
        }
    }

    // MARK: - CLLocationManagerDelegate

    nonisolated func locationManagerDidChangeAuthorization(
        _ manager: CLLocationManager
    ) {

        MainActor.assumeIsolated {
            self.checkAuthorization()
        }
    }

    nonisolated func locationManager(
        _ manager: CLLocationManager,
        didUpdateLocations locations: [CLLocation]
    ) {

        MainActor.assumeIsolated {

            guard self.isLoading else { return }

            guard let location = locations.last(
                where: { $0.horizontalAccuracy >= 0 }
            ) else {

                self.isLoading = false
                self.errorMessage =
                    "Impossible de déterminer votre position."

                return
            }
            self.errorMessage = nil

            let latitude = location.coordinate.latitude
            let longitude = location.coordinate.longitude

            Task {
                await self.resolvePlace(
                    latitude: latitude,
                    longitude: longitude
                )
            }
        }
    }

    nonisolated func locationManager(
        _ manager: CLLocationManager,
        didFailWithError error: Error
    ) {
        let message: String

        if let clError = error as? CLError,
           clError.code == .locationUnknown {

            message = "Position temporairement indisponible. Réessayez."

        } else {

            message = error.localizedDescription
        }

        MainActor.assumeIsolated {

            self.isLoading = false

            self.errorMessage = message
        }
    }

    // MARK: - Reverse Geocoding

    private func resolvePlace(
        latitude: Double,
        longitude: Double
    ) async {

        let initialPlace = Place(
            name: String(
                format: "GPS %.4f, %.4f",
                latitude,
                longitude
            ),
            displayName: "Position GPS",
            latitude: latitude,
            longitude: longitude
        )

        if let suggestion = try? await geocoder.suggestion(
            for: initialPlace
        ) {

            place = Place(
                id: initialPlace.id,
                name: suggestion.name,
                displayName: suggestion.address,
                latitude: latitude,
                longitude: longitude
            )

        } else {

            place = initialPlace
        }

        isLoading = false
    }
}
