//
//  PlaceSearchView.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//


import SwiftUI

struct PlaceSearchView: View {

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var viewModel = PlaceSearchViewModel()
    @FocusState private var isSearchFocused: Bool

    var body: some View {

        NavigationStack {
            VStack(spacing: 16) {

                HStack {
                    TextField(
                        "Adresse, ville ou pays",
                        text: $viewModel.query
                    )
                    .textFieldStyle(.roundedBorder)
                    .focused($isSearchFocused)
                    .submitLabel(.search)
                    .disabled(viewModel.isLoading)
                    .onSubmit {
                        startSearch()
                    }

                    Button {
                        startSearch()
                    } label: {
                        Image(systemName: "magnifyingglass")
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(viewModel.isLoading)
                }
                .padding(.horizontal)

                resultsView
                    .frame(maxHeight: .infinity)

                Text("© OpenStreetMap contributors")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .navigationTitle("Choisir un lieu")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                isSearchFocused = true
            }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fermer") {
                        dismiss()
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var resultsView: some View {

        switch viewModel.state {

        case .idle:
            ContentUnavailableView(
                "Rechercher un lieu",
                systemImage: "magnifyingglass",
                description: Text(
                    "Saisissez une ville, une adresse ou un pays."
                )
            )

        case .loading:
            ProgressView("Recherche en cours...")

        case .loaded(let places):

            if places.isEmpty {
                ContentUnavailableView.search(
                    text: viewModel.query
                )
            } else {
                List(places) { place in

                    Button {
                        appState.selectPlace(place)
                        dismiss()
                    } label: {
                        VStack(alignment: .leading, spacing: 5) {

                            Text(place.name)
                                .font(.headline)
                                .foregroundStyle(.primary)

                            Text(place.displayName)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .listStyle(.plain)
            }

        case .failed(let message):

            ContentUnavailableView {
                Label(
                    "Recherche impossible",
                    systemImage: "wifi.slash"
                )
            } description: {
                Text(message)
            } actions: {
                Button("Réessayer") {
                    startSearch()
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private func startSearch() {
        isSearchFocused = false
        
        Task {
            await viewModel.search()
        }
    }
}

#Preview {
    PlaceSearchView()
        .environment(AppState())
}
