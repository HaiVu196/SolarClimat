//
//  MapPickerView.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//


import SwiftUI
import MapKit
import UIKit

struct MapPickerView: View {
    
    let onBack: (() -> Void)?
    let onConfirm: ((Place) -> Void)?
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @State private var mapPlaceViewModel = MapPlaceViewModel()

    @State private var pendingConfirmation: Place?
    
    @State private var draftPlace: Place?
    
    @State private var locationViewModel = LocationViewModel()

    @State private var gpsCenter: Place?

    @Environment(\.openURL) private var openURL

    init(
        initialPlace: Place? = nil,
        onBack: (() -> Void)? = nil,
        onConfirm: ((Place) -> Void)? = nil
    ) {

        self.onBack = onBack

        self.onConfirm = onConfirm

        _draftPlace = State(initialValue: initialPlace)
    }
    
    var body: some View {

        NavigationStack {

            VStack(spacing: 12) {

                Label(
                    "Appuyez longuement sur la carte",
                    systemImage: "hand.tap"
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)

                LongPressMap(place: draftPlace,gpsCenter: gpsCenter
                ) { coordinate in

                    draftPlace = Place(
                        name: "Point sélectionné",
                        displayName: "Position sur la carte",
                        latitude: coordinate.latitude,
                        longitude: coordinate.longitude
                    )
                }
                .clipShape(RoundedRectangle(cornerRadius: 16))
                
                
                Button {
                    locationViewModel.requestPosition()
                } label: {

                    HStack {

                        if locationViewModel.isLoading {
                            ProgressView()
                        } else {
                            Image(systemName: "location.fill")
                        }

                        Text(
                            locationViewModel.isLoading
                            ? "Localisation en cours..."
                            : "Ma position actuelle"
                        )
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(locationViewModel.isLoading)

                if let error = locationViewModel.errorMessage {

                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)

                    if locationViewModel.permissionDenied {

                        Button("Ouvrir les Réglages") {

                            if let url = URL(
                                string: UIApplication.openSettingsURLString
                            ) {
                                openURL(url)
                            }
                        }
                    }
                }


                
                if let place = draftPlace {

                    GroupBox("Coordonnées GPS") {

                        VStack(alignment: .leading, spacing: 8) {

                            Text(place.name)
                                .font(.headline)

                            Text(place.displayName)
                                .font(.caption)
                                .foregroundStyle(.secondary)

                            Text("Latitude : \(place.latitude, specifier: "%.4f")")

                            Text("Longitude : \(place.longitude, specifier: "%.4f")")
                        }
                        .frame(
                            maxWidth: .infinity,
                            alignment: .leading
                        )
                    }
                }

                if pendingConfirmation != nil {

                    ProgressView("Identification du lieu...")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Button(action: {

                    if let place = draftPlace {
                        pendingConfirmation = place
                    }

                }, label: {

                    Label(
                        "Choisir ce lieu",
                        systemImage: "checkmark.circle.fill"
                    )
                    .frame(maxWidth: .infinity)

                })
                .buttonStyle(.borderedProminent)
                .disabled(
                    draftPlace == nil || pendingConfirmation != nil
                )

                }
            .padding()
            .navigationTitle("Carte")
            .navigationBarTitleDisplayMode(.inline)
            
            .onChange(of: locationViewModel.place) { _, newPlace in

                if let newPlace {

                    draftPlace = newPlace

                    gpsCenter = newPlace
                }
            }

            // MARK: - Géocodage inverse

            .task(id: pendingConfirmation?.id) {

                guard let place = pendingConfirmation else {
                    return
                }

                do {

                    let resolvedPlace =
                        try await mapPlaceViewModel.resolvePlace(place)

                    try Task.checkCancellation()

                    guard pendingConfirmation?.id == place.id,

                          draftPlace?.id == place.id else {

                        return
                    }

                    if let onConfirm {

                        onConfirm(resolvedPlace)

                    } else {

                        appState.selectPlace(resolvedPlace)
                    }

                    pendingConfirmation = nil

                    dismiss()

                } catch {

                    if pendingConfirmation?.id == place.id {

                        pendingConfirmation = nil
                    }
                }
            }
            .onChange(of: draftPlace?.id) { _, _ in

                pendingConfirmation = nil
            }

            
            .toolbar {

                if let onBack {

                    ToolbarItem(placement: .topBarLeading) {

                        Button {

                            onBack()

                        } label: {

                            Label(
                                "Retour",
                                systemImage: "chevron.left"
                            )
                        }
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {

                    Button("Fermer") {
                        dismiss()
                    }
                }
            }

        }
    }
}

// MARK: - MapKit

private struct LongPressMap: UIViewRepresentable {

    let place: Place?
    let gpsCenter: Place?
    let onSelect: (CLLocationCoordinate2D) -> Void
    

    func makeUIView(context: Context) -> MKMapView {

        let map = MKMapView()

        let center = CLLocationCoordinate2D(
            latitude: place?.latitude ?? 46.6,
            longitude: place?.longitude ?? 2.5
        )

        let region = MKCoordinateRegion(
            center: center,
            latitudinalMeters: place == nil ? 1_000_000 : 20_000,
            longitudinalMeters: place == nil ? 1_000_000 : 20_000
        )

        map.setRegion(region, animated: false)

        let gesture = UILongPressGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleLongPress(_:))
        )

        gesture.minimumPressDuration = 0.5

        map.addGestureRecognizer(gesture)

        return map
    }

    
    func updateUIView(
        _ map: MKMapView,
        context: Context
    ) {

        context.coordinator.onSelect = onSelect

        // MARK: - Annotation

        map.removeAnnotations(map.annotations)

        if let place {

            let annotation = MKPointAnnotation()

            annotation.title = place.name

            annotation.coordinate = CLLocationCoordinate2D(
                latitude: place.latitude,
                longitude: place.longitude
            )

            map.addAnnotation(annotation)
        }

        // MARK: - Recentrage GPS

        if let gpsCenter,
           context.coordinator.lastGPSCenterID != gpsCenter.id {

            context.coordinator.lastGPSCenterID = gpsCenter.id

            let coordinate = CLLocationCoordinate2D(
                latitude: gpsCenter.latitude,
                longitude: gpsCenter.longitude
            )

            let region = MKCoordinateRegion(
                center: coordinate,
                latitudinalMeters: 5000,
                longitudinalMeters: 5000
            )

            map.setRegion(region, animated: true)
        }
    }


    func makeCoordinator() -> Coordinator {
        Coordinator(onSelect: onSelect)
    }

    @MainActor
    final class Coordinator: NSObject {
        var lastGPSCenterID: UUID?

        var onSelect: (CLLocationCoordinate2D) -> Void

        init(
            onSelect: @escaping (CLLocationCoordinate2D) -> Void
        ) {
            self.onSelect = onSelect
        }

        @objc func handleLongPress(
            _ gesture: UILongPressGestureRecognizer
        ) {

            guard gesture.state == .began,
                  let map = gesture.view as? MKMapView
            else {
                return
            }

            let point = gesture.location(in: map)

            let coordinate = map.convert(
                point,
                toCoordinateFrom: map
            )

            onSelect(coordinate)
        }
    }
}

#Preview {
    MapPickerView()
        .environment(AppState())
}
