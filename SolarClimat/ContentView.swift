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
            Text("Réchauffement climatique")
                .tabItem {
                    Label("Climat", systemImage: "thermometer")
                }

            Text("Production solaire")
                .tabItem {
                    Label("Solaire", systemImage: "sun.max.fill")
                }

            Text("Rentabilité solaire")
                .tabItem {
                    Label("Rentabilité", systemImage: "chart.line.uptrend.xyaxis")
                }

            Text("Détection des incendies")
                .tabItem {
                    Label("Incendies", systemImage: "flame.fill")
                }
        }
        .tint(.purple)
    }
}

#Preview {
    ContentView()
}
