//
//  FavoritesView.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//



import SwiftUI

struct FavoritesView: View {

    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var editingPlace: Place?

    var body: some View {

        NavigationStack {

            Group {

                if appState.favorites.isEmpty {

                    ContentUnavailableView(
                        "Aucun favori",
                        systemImage: "star",
                        description: Text(
                            "Ajoutez vos lieux préférés."
                        )
                    )

                } else {

                    List {

                        ForEach(appState.favorites) { place in

                            HStack(spacing: 16) {

                                // MARK: - Sélection

                                Button {

                                    appState.selectPlace(place)
                                    dismiss()

                                } label: {

                                    HStack(spacing: 12) {

                                        Image(systemName: "star.fill")
                                            .foregroundStyle(.yellow)

                                        VStack(
                                            alignment: .leading,
                                            spacing: 5
                                        ) {

                                            Text(place.name)
                                                .font(.headline)
                                                .foregroundStyle(.primary)

                                            Text(place.displayName)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                                .lineLimit(2)
                                        }

                                        Spacer(minLength: 0)
                                    }
                                    .frame(
                                        maxWidth: .infinity,
                                        alignment: .leading
                                    )
                                    .contentShape(Rectangle())
                                }
                                .buttonStyle(.borderless)

                                // MARK: - Renommer

                                Button {

                                    editingPlace = place

                                } label: {

                                    Image(systemName: "pencil")
                                        .foregroundStyle(.green)
                                        .frame(
                                            minWidth: 44,
                                            minHeight: 44
                                        )
                                }
                                .buttonStyle(.borderless)
                                .accessibilityLabel("Renommer")

                                // MARK: - Supprimer

                                Button(role: .destructive) {

                                    withAnimation {

                                        appState.removeFavorite(place)
                                    }

                                } label: {

                                    Image(systemName: "trash")
                                        .foregroundStyle(.red)
                                        .frame(
                                            minWidth: 44,
                                            minHeight: 44
                                        )
                                }
                                .buttonStyle(.borderless)
                                .accessibilityLabel("Supprimer")
                            }
                            .padding(.vertical, 4)
                            .swipeActions(edge: .trailing) {

                                Button(role: .destructive) {

                                    appState.removeFavorite(place)

                                } label: {

                                    Label(
                                        "Supprimer",
                                        systemImage: "trash"
                                    )
                                }

                                Button {

                                    editingPlace = place

                                } label: {

                                    Label(
                                        "Renommer",
                                        systemImage: "pencil"
                                    )
                                }
                                .tint(.green)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Favoris")
            .toolbar {

                ToolbarItem(placement: .cancellationAction) {

                    Button("Fermer") {
                        dismiss()
                    }
                }
            }
            .sheet(item: $editingPlace) { place in

                FavoriteNameView(
                    place: place,
                    isEditing: true
                )
            }
        }
    }
}

#Preview {
    FavoritesView()
        .environment(AppState())
}
