//
//  PlaceSearchView.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//


import SwiftUI

struct PlaceSearchView: View {
    
    let onSelect: (Place) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(AppState.self) private var appState
    @Bindable var viewModel: PlaceSearchViewModel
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

            if appState.recentPlaces.isEmpty {

                ContentUnavailableView(
                    "Rechercher un lieu",
                    systemImage: "magnifyingglass",
                    description: Text(
                        "Saisissez une ville, une adresse ou un pays."
                    )
                )

            } else {

                recentSearchesView
            }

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
                        onSelect(place)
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
    
    private var recentSearchesView: some View {

        List {

            Section {

                ForEach(appState.recentPlaces) { place in

                    Button {
                        onSelect(place)
                    } label: {

                        HStack(spacing: 12) {

                            Image(systemName: "clock.arrow.circlepath")
                                .foregroundStyle(.secondary)

                            VStack(alignment: .leading, spacing: 5) {

                                Text(place.name)
                                    .font(.headline)
                                    .foregroundStyle(.primary)

                                Text(place.displayName)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

            } header: {

                HStack {

                    Text("Recherches récentes")

                    Spacer()

                    Button("Effacer") {

                        withAnimation {
                            appState.clearRecentPlaces()
                        }
                    }
                    .font(.caption)
                    .textCase(nil)
                }
            }
        }
        .listStyle(.insetGrouped)
    }


    private func startSearch() {
        isSearchFocused = false
        
        Task {
            await viewModel.search()
        }
    }
}

#Preview {
    PlaceSearchView(
        onSelect: { place in
            print(place.name)
        },
        viewModel: PlaceSearchViewModel()
    )
    .environment(AppState())
}
