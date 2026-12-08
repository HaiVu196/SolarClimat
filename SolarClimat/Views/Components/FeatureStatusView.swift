//
//  FeatureStatusView.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//


import SwiftUI

struct FeatureStatusView<Value, Content: View>: View {

    let state: LoadState<Value>

    let retry: () -> Void

    @ViewBuilder let content: (Value) -> Content

    var body: some View {

        switch state {

        case .idle:

            ContentUnavailableView(
                "Aucun lieu sélectionné",
                systemImage: "map",
                description: Text(
                    "Choisissez un lieu pour afficher les données."
                )
            )
            
        case .loading:

            ProgressView("Chargement des données...")
                .frame(maxWidth: .infinity)
                .padding(40)

        case .failed(let message):

            ContentUnavailableView {

                Label(
                    "Erreur de chargement",
                    systemImage: "wifi.slash"
                )

            } description: {

                Text(message)

            } actions: {

                Button("Réessayer") {
                    retry()
                }
                .buttonStyle(.borderedProminent)
            }

        case .loaded(let value):

            content(value)
        }
    }
}
