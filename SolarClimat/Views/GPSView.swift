//
//  GPSView.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//


import SwiftUI
import UIKit

@MainActor
struct GPSView: View {

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @State private var viewModel = LocationViewModel()

    var body: some View {

        NavigationStack {

            VStack(spacing: 24) {

                Image(systemName: "location.circle.fill")
                    .font(.system(size: 65))
                    .foregroundStyle(.green)

                Text("Ma position actuelle")
                    .font(.title2.bold())

                if viewModel.isLoading {

                    ProgressView(
                        "Localisation en cours..."
                    )

                } else if let place = viewModel.place {

                    GroupBox("Position détectée") {

                        VStack(
                            alignment: .leading,
                            spacing: 12
                        ) {

                            Text(place.name)
                                .font(.headline)

                            Text(place.displayName)
                                .foregroundStyle(.secondary)

                            Divider()

                            LabeledContent("Latitude") {

                                Text(
                                    place.latitude,
                                    format: .number.precision(
                                        .fractionLength(4)
                                    )
                                )
                            }

                            LabeledContent("Longitude") {

                                Text(
                                    place.longitude,
                                    format: .number.precision(
                                        .fractionLength(4)
                                    )
                                )
                            }
                        }
                    }

                    Button {

                        appState.selectPlace(place)
                        dismiss()

                    } label: {

                        Label(
                            "Utiliser cette position",
                            systemImage: "checkmark.circle.fill"
                        )
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)

                } else if let error = viewModel.errorMessage {

                    ContentUnavailableView(
                        "Localisation indisponible",
                        systemImage: "location.slash",
                        description: Text(error)
                    )

                    if viewModel.permissionDenied {

                        Button("Ouvrir les Réglages") {

                            if let url = URL(
                                string: UIApplication.openSettingsURLString
                            ) {
                                openURL(url)
                            }
                        }
                        .buttonStyle(.bordered)

                    }
                } else {

                    Text(
                        "Utilisez votre position pour analyser les données climatiques locales."
                    )
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                }

                if !viewModel.isLoading {

                    Button {

                        viewModel.requestPosition()

                    } label: {

                        Label(
                            viewModel.place == nil
                                ? "Me localiser"
                                : "Actualiser ma position",
                            systemImage: "location.fill"
                        )
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }

                Spacer()
            }
            .padding()
            .navigationTitle("Localisation")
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

#Preview {
    GPSView()
        .environment(AppState())
}
