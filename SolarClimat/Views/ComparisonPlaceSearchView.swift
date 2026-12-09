//
//  ComparisonPlaceSearchView.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//

import SwiftUI

struct ComparisonPlaceSearchView: View {

    let onSelect: (Place) -> Void

    @State private var viewModel =
        PlaceSearchViewModel()

    var body: some View {

        PlaceSearchView(

            onSelect: onSelect,

            viewModel: viewModel
        )
    }
}
