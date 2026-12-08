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

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var draftPlace: Place?

    init(initialPlace: Place? = nil) {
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

                LongPressMap(place: draftPlace) { coordinate in

                    draftPlace = Place(
                        name: "Point sélectionné",
                        displayName: "Position sur la carte",
                        latitude: coordinate.latitude,
                        longitude: coordinate.longitude
                    )
                }
                .clipShape(RoundedRectangle(cornerRadius: 16))

                if let place = draftPlace {

                    GroupBox("Coordonnées GPS") {

                        VStack(alignment: .leading, spacing: 8) {

                            Text("Latitude : \(place.latitude, specifier: "%.4f")")

                            Text("Longitude : \(place.longitude, specifier: "%.4f")")
                        }
                        .frame(
                            maxWidth: .infinity,
                            alignment: .leading
                        )
                    }
                }

                Button {
                    if let place = draftPlace {
                        appState.selectPlace(place)
                        dismiss()
                    }
                } label: {
                    Label(
                        "Choisir ce lieu",
                        systemImage: "checkmark.circle.fill"
                    )
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(draftPlace == nil)
            }
            .padding()
            .navigationTitle("Carte")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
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
    }

    func makeCoordinator() -> Coordinator {
        Coordinator(onSelect: onSelect)
    }

    @MainActor
    final class Coordinator: NSObject {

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
