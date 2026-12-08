//
//  FeatureView.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//


import SwiftUI

struct FeatureView: View {

    let title: String

    @Environment(AppState.self) private var appState

    @State private var showSearch = false

    var body: some View {

        NavigationStack {

            VStack(spacing: 20) {

                Button {
                    showSearch = true
                } label: {
                    HStack {

                        Image(systemName: "mappin.circle.fill")

                        Text(
                            appState.selectedPlace?.name
                            ?? "Choisir un lieu"
                        )

                        Spacer()

                        Image(systemName: "chevron.down")
                    }
                    .padding()
                    .background(
                        Color.black.opacity(0.1),
                        in: RoundedRectangle(cornerRadius: 12)
                    )
                }

                if let place = appState.selectedPlace {

                    GroupBox("Coordonnées GPS") {
                        VStack(alignment: .leading, spacing: 10) {

                            Text(place.displayName)
                                .font(.headline)

                            Text("Latitude : \(place.latitude)")

                            Text("Longitude : \(place.longitude)")
                        }
                        .frame(
                            maxWidth: .infinity,
                            alignment: .leading
                        )
                    }

                    Spacer()

                } else {

                    ContentUnavailableView(
                        "Aucun lieu sélectionné",
                        systemImage: "map",
                        description: Text(
                            "Choisissez un lieu pour afficher les données."
                        )
                    )
                }
            }
            .padding()
            .navigationTitle(title)
            .sheet(isPresented: $showSearch) {
                PlaceSearchView()
            }
        }
    }
}

#Preview {
    FeatureView(title: "Climat")
        .environment(AppState())
}
