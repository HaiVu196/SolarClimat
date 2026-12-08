//
//  SolarClimatApp.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//


import SwiftUI

@main
struct SolarClimatApp: App {

    @State private var appState = AppState()

    var body: some Scene {

        WindowGroup {
            ContentView()
                .environment(appState)
        }
    }
}
