//
//  FeatureView.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//



import SwiftUI

struct FeatureView<FeatureContent: View>: View {

    let title: String
    let featureContent: (Place) -> FeatureContent
    init(
            title: String,
            @ViewBuilder featureContent: @escaping (Place) -> FeatureContent
        ) {

            self.title = title

            self.featureContent = featureContent
        }
    @Environment(AppState.self) private var appState

    @State private var activeSheet: Sheet?
    
    private enum Sheet: String, Identifiable {

        case search
        case map
        case favorites
        case favoriteName
        case comparison

        var id: String { rawValue }
    }
        
    
    var body: some View {

        NavigationStack {

            AdaptiveFeatureLayout {

                // MARK: - Sélection du lieu

                VStack(spacing: 20) {

                    Button {

                        activeSheet = .search

                    } label: {

                        HStack(spacing: 12) {

                            Image(systemName: "magnifyingglass")
                                .font(.title3)

                            Text("Rechercher un lieu")
                                .font(.headline)

                            Spacer()

                            Image(systemName: "keyboard")
                                .font(.title3)
                        }
                        .foregroundStyle(.green)
                        .padding()
                        .background(

                            Color.green.opacity(0.1),

                            in: RoundedRectangle(
                                cornerRadius: 12
                            )
                        )
                    }

                    Button {

                        activeSheet = .map

                    } label: {

                        Label(

                            "Choisir sur la carte",

                            systemImage: "map"
                        )
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)

                    if let place = appState.selectedPlace {

                        GroupBox("Coordonnées GPS") {

                            VStack(
                                alignment: .leading,
                                spacing: 10
                            ) {

                                Text(place.displayName)
                                    .font(.headline)

                                Text(
                                    "Latitude : \(place.latitude, specifier: "%.4f")"
                                )

                                Text(
                                    "Longitude : \(place.longitude, specifier: "%.4f")"
                                )
                            }
                            .frame(
                                maxWidth: .infinity,
                                alignment: .leading
                            )
                        }
                    }
                }

            } content: {

                // MARK: - Contenu de la fonctionnalité

                if let place = appState.selectedPlace {

                    featureContent(place)

                } else {

                    ContentUnavailableView(

                        "Aucun lieu sélectionné",

                        systemImage: "map",

                        description: Text(

                            "Choisissez un lieu pour afficher les données."
                        )
                    )
                    .padding(.vertical, 30)
                }
            }
            .navigationTitle(title)
            .toolbar {

                ToolbarItem(placement: .topBarLeading) {

                    Menu {

                        Button {
                            activeSheet = .favorites
                        } label: {
                            Label("Favoris", systemImage: "star")
                        }

                        Button {
                            activeSheet = .search
                        } label: {
                            Label(
                                "Rechercher un lieu",
                                systemImage: "magnifyingglass"
                            )
                        }

                        Button {
                            activeSheet = .map
                        } label: {
                            Label("Carte", systemImage: "map")
                        }
                        Divider()

                        Button {

                            if appState.comparisonViewModel.firstPlace == nil,

                               let place = appState.selectedPlace {

                                appState.comparisonViewModel.select(
                                    place,
                                    for: .a
                                )
                            }

                            activeSheet = .comparison

                        } label: {

                            Label(
                                "Comparer deux lieux",
                                systemImage: "arrow.left.arrow.right"
                            )
                        }

                    } label: {
                        Image(systemName: "line.3.horizontal")
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {

                    if let place = appState.selectedPlace {

                        Button {

                            if appState.isFavorite(place) {

                                appState.removeFavorite(place)

                            } else {

                                activeSheet = .favoriteName
                            }

                        } label: {

                            Image(
                                systemName:
                                    appState.isFavorite(place)
                                    ? "star.fill"
                                    : "star"
                            )
                            .foregroundStyle(
                                appState.isFavorite(place)
                                ? Color.yellow
                                : Color.green
                            )
                        }
                        .accessibilityLabel("Favori")
                    }
                }
            }
            
            .sheet(item: $activeSheet) { sheet in

                switch sheet {

                case .search:
                    
                    PlaceSearchFlowView()

                case .map:

                    MapPickerView(
                        initialPlace: appState.selectedPlace
                    )

                case .favorites:

                    FavoritesView()

                case .favoriteName:

                    if let place = appState.selectedPlace {

                        FavoriteNameView(place: place)
                    }
                case .comparison:

                    ComparisonView(
                        viewModel: appState.comparisonViewModel
                    )
                }
            }
        }
    }
}
extension FeatureView where FeatureContent == EmptyView {

    init(title: String) {

        self.init(title: title) { _ in

            EmptyView()
        }
    }
}
#Preview {
    FeatureView(title: "Climat")
        .environment(AppState())
}

