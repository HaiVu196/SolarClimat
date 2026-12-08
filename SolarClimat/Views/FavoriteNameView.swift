//
//  FavoriteNameView.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//


import SwiftUI

struct FavoriteNameView: View {

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel: FavoriteNameViewModel

    let isEditing: Bool

    init(place: Place, isEditing: Bool = false) {

        self.isEditing = isEditing

        _viewModel = State(
            initialValue: FavoriteNameViewModel(place: place)
        )
    }

    var body: some View {

        NavigationStack {

            Form {

                Section("Nom du favori") {

                    TextField(
                        "Ex : Maison, Université...",
                        text: $viewModel.name
                    )
                    .textInputAutocapitalization(.sentences)
                }

                Section("Localisation") {

                    if viewModel.isLoading {

                        ProgressView("Recherche du nom du lieu...")

                    } else if let suggestion = viewModel.suggestedName {

                        Button {
                            viewModel.useSuggestion()
                        } label: {

                            Label(
                                suggestion,
                                systemImage: "mappin.circle.fill"
                            )
                        }

                    } else if viewModel.suggestionFailed {

                        Text("Nom du lieu indisponible. Vous pouvez saisir un nom manuellement.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    Text(viewModel.displayName)

                    LabeledContent("Latitude") {

                        Text(
                            viewModel.place.latitude,
                            format: .number.precision(
                                .fractionLength(4)
                            )
                        )
                    }

                    LabeledContent("Longitude") {

                        Text(
                            viewModel.place.longitude,
                            format: .number.precision(
                                .fractionLength(4)
                            )
                        )
                    }
                }
            }
            .navigationTitle(
                isEditing ? "Renommer" : "Nouveau favori"
            )
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {

                ToolbarItem(placement: .cancellationAction) {

                    Button("Annuler") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .confirmationAction) {

                    Button("Enregistrer") {

                        appState.saveNamedFavorite(
                            viewModel.place,
                            name: viewModel.cleanedName,
                            displayName: viewModel.displayName
                        )

                        dismiss()
                    }
                    .disabled(viewModel.cleanedName.isEmpty)
                }
            }
            .task {
                await viewModel.loadSuggestion()
            }
        }
    }
}

#Preview {
    FavoriteNameView(
        place: Place(
            name: "Orléans",
            displayName: "Orléans, France",
            latitude: 47.902,
            longitude: 1.909
        )
    )
    .environment(AppState())
}
