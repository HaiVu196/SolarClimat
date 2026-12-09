//
//  ContentView.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//




import SwiftUI

struct ContentView: View {

    var body: some View {

        TabView {

            FeatureView(title: "Climat") { place in

                ClimateView(place: place)
                    .id(place)
            }
            .tabItem {

                Label(
                    "Climat",
                    systemImage: "thermometer"
                )
            }

            FeatureView(title: "Solaire") { place in

                SolarView(place: place)
                    .id(place)

            }
            .tabItem {

                Label(
                    "Solaire",
                    systemImage: "sun.max.fill"
                )
            }

            FeatureView(title: "Rentabilité") { place in

                ProfitabilityView(place: place)
                    .id(place)

            }
            .tabItem {

                Label(
                    "Rentabilité",
                    systemImage: "chart.line.uptrend.xyaxis"
                )
            }

            FeatureView(title: "Incendies") { place in

                FireView(place: place)
                    .id(place)

            }
            .tabItem {

                Label(
                    "Incendies",
                    systemImage: "flame.fill"
                )
            }
        }
        .tint(.green)
        
    }
}

#Preview {
    ContentView()
        .environment(AppState())
}
