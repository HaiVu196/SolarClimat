//
//  FireMapView.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import SwiftUI
import MapKit

struct FireMapView: View {

    let place: Place

    let analysis: FireAnalysis

    @State private var selectedDetection: FireDetection?

    @State private var cameraPosition: MapCameraPosition

    // MARK: - Initialisation

    init(
        place: Place,
        analysis: FireAnalysis
    ) {

        self.place = place

        self.analysis = analysis

        _cameraPosition = State(
            initialValue: .region(
                Self.makeRegion(
                    place: place,
                    boxes: analysis.searchResult.boundingBoxes
                )
            )
        )
    }

    // MARK: - Body

    var body: some View {

        VStack(alignment: .leading, spacing: 12) {

            Text("Carte des détections")
                .font(.headline)

            Map(position: $cameraPosition) {

                // Zone de recherche

                ForEach(
                    analysis.searchResult.boundingBoxes,
                    id: \.self
                ) { box in

                    if box.east - box.west < 180 {

                        MapPolygon(
                            coordinates: corners(for: box)
                        )
                        .foregroundStyle(
                            Color.green.opacity(0.08)
                        )
                        .stroke(
                            Color.green,
                            lineWidth: 2
                        )
                    }
                }

                // Lieu sélectionné

                Marker(
                    place.name,
                    systemImage: "mappin",
                    coordinate: CLLocationCoordinate2D(
                        latitude: place.latitude,
                        longitude: place.longitude
                    )
                )
                .tint(.blue)

                // Détections thermiques

                ForEach(analysis.mapDetections) { detection in

                    Annotation(
                        "Détection thermique",
                        coordinate: detection.coordinate
                    ) {

                        Button {

                            selectedDetection = detection

                        } label: {

                            Circle()
                                .fill(
                                    confidenceColor(
                                        FireConfidence(
                                            code: detection.confidence
                                        )
                                    )
                                )
                                .frame(width: 12, height: 12)
                                .overlay {

                                    Circle()
                                        .strokeBorder(
                                            Color.white,
                                            lineWidth: 1
                                        )
                                }
                                .padding(6)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(
                            "Afficher la détection thermique"
                        )
                    }
                    .annotationTitles(.hidden)
                }
            }
            .mapStyle(.standard)
            .frame(height: 340)
            .clipShape(
                RoundedRectangle(cornerRadius: 16)
            )

            Button {

                withAnimation {

                    cameraPosition = .region(
                        Self.makeRegion(
                            place: place,
                            boxes: analysis.searchResult.boundingBoxes
                        )
                    )
                }

            } label: {

                Label(
                    "Recentrer la carte",
                    systemImage: "scope"
                )
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)

            legend

            Text(
                "\(analysis.mapDetections.count) détections affichées sur \(analysis.statistics.totalDetections)."
            )
            .font(.caption)
            .foregroundStyle(.secondary)

            if analysis.mapDetections.count
                < analysis.statistics.totalDetections {

                Text(
                    "La carte affiche un échantillon des détections. Les statistiques utilisent toutes les données reçues."
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .sheet(item: $selectedDetection) { detection in

            detectionDetails(detection)
        }
    }

    // MARK: - Légende

    private var legend: some View {

        VStack(alignment: .leading, spacing: 8) {

            Label(
                "Lieu sélectionné",
                systemImage: "mappin.circle.fill"
            )
            .foregroundStyle(.blue)

            Label(
                "Zone de recherche",
                systemImage: "rectangle.dashed"
            )
            .foregroundStyle(.green)

            Divider()

            Text("Confiance des détections")
                .font(.caption.bold())

            ForEach(
                FireConfidence.allCases,
                id: \.self
            ) { level in

                HStack(spacing: 8) {

                    Circle()
                        .fill(confidenceColor(level))
                        .frame(width: 10, height: 10)

                    Text(level.rawValue)
                }
            }
        }
        .font(.caption)
    }
    // MARK: - Rectangle géographique

    private func corners(
        for box: BoundingBox
    ) -> [CLLocationCoordinate2D] {

        [
            CLLocationCoordinate2D(
                latitude: box.south,
                longitude: box.west
            ),

            CLLocationCoordinate2D(
                latitude: box.north,
                longitude: box.west
            ),

            CLLocationCoordinate2D(
                latitude: box.north,
                longitude: box.east
            ),

            CLLocationCoordinate2D(
                latitude: box.south,
                longitude: box.east
            )
        ]
    }

    // MARK: - Région de la carte

    private static func makeRegion(
        place: Place,
        boxes: [BoundingBox]
    ) -> MKCoordinateRegion {

        let south = boxes.map(\.south).min()
            ?? place.latitude

        let north = boxes.map(\.north).max()
            ?? place.latitude

        let longitudeWidth = boxes.reduce(0.0) {

            $0 + ($1.east - $1.west)
        }

        return MKCoordinateRegion(

            center: CLLocationCoordinate2D(
                latitude: place.latitude,
                longitude: place.longitude
            ),

            span: MKCoordinateSpan(

                latitudeDelta: min(
                    170,
                    max(0.05, (north - south) * 1.25)
                ),

                longitudeDelta: min(
                    360,
                    max(0.05, longitudeWidth * 1.25)
                )
            )
        )
    }

    // MARK: - Détails d'une détection

    private func detectionDetails(
        _ detection: FireDetection
    ) -> some View {

        NavigationStack {

            List {

                Section("Observation satellite") {

                    LabeledContent(
                        "Satellite",
                        value: detection.satellite
                    )

                    LabeledContent(
                        "Source",
                        value: detection.source.rawValue
                    )

                    LabeledContent(
                        "Date UTC",
                        value: FIRMSDate.format(
                            detection.acquisitionDate
                        )
                    )

                    LabeledContent(
                        "Heure UTC",
                        value: detection.acquisitionTime
                    )

                    LabeledContent(
                        "Confiance",
                        value: detection.confidenceLabel
                    )

                    LabeledContent(
                        "Observation",
                        value: detection.dayNight == "D"
                            ? "Jour"
                            : detection.dayNight == "N"
                                ? "Nuit"
                                : "Inconnue"
                    )
                }

                Section("Puissance radiative") {

                    if let frp = detection.frp {

                        Text(
                            "\(frp, specifier: "%.2f") MW"
                        )
                        .font(.title2.bold())
                        .foregroundStyle(.orange)

                    } else {

                        Text("FRP indisponible")
                            .foregroundStyle(.secondary)
                    }

                    Text(
                        "La FRP mesure la puissance radiative estimée de l’anomalie thermique."
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                Section("Coordonnées GPS") {

                    LabeledContent {

                        Text(
                            detection.latitude,
                            format: .number.precision(
                                .fractionLength(5)
                            )
                        )

                    } label: {

                        Text("Latitude")
                    }

                    LabeledContent {

                        Text(
                            detection.longitude,
                            format: .number.precision(
                                .fractionLength(5)
                            )
                        )

                    } label: {

                        Text("Longitude")
                    }
                }
            }
            .navigationTitle("Détection thermique")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {

                ToolbarItem(
                    placement: .topBarTrailing
                ) {

                    Button("Fermer") {

                        selectedDetection = nil
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
    private func confidenceColor(
        _ level: FireConfidence
    ) -> Color {

        switch level {

        case .low:
            return .yellow

        case .nominal:
            return .orange

        case .high:
            return .red

        case .unknown:
            return .gray
        }
    }
}
