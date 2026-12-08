//
//  PlaceSearchViewModel.swift
//  SolarClimat
//
//  Created by tplocal on 08/12/2026.
//


import Foundation
import Observation

@MainActor
@Observable
final class PlaceSearchViewModel {

    enum State {
        case idle
        case loading
        case loaded([Place])
        case failed(String)
    }

    var query = ""
    private(set) var state: State = .idle

    private let service: NominatimService

    init(service: NominatimService? = nil) {
        self.service = service ?? .shared
    }

    var isLoading: Bool {
        if case .loading = state {
            return true
        }

        return false
    }

    func search() async {

        guard !isLoading else { return }

        let text = query.trimmingCharacters(
            in: .whitespacesAndNewlines
        )

        guard !text.isEmpty else {
            state = .idle
            return
        }

        state = .loading

        do {
            let places = try await service.search(query: text)
            state = .loaded(places)
        } catch {
            state = .failed(error.localizedDescription)
        }
    }
}
