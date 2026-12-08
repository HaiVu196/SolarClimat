
import SwiftUI

struct PlaceSearchFlowView: View {

    @Environment(AppState.self) private var appState

    @State private var previewPlace: Place?

    @State private var searchViewModel =
        PlaceSearchViewModel()

    var body: some View {

        ZStack {

            if let place = previewPlace {

                MapPickerView(
                    initialPlace: place,
                    onBack: {

                        withAnimation(
                            .easeInOut(duration: 0.35)
                        ) {
                            previewPlace = nil
                        }
                    }
                )
                .transition(
                    .move(edge: .trailing)
                    .combined(with: .opacity)
                )
                .zIndex(1)

            } else {

                PlaceSearchView(

                    onSelect: { place in

                        appState.addRecentPlace(place)

                        withAnimation(
                            .easeInOut(duration: 0.35)
                        ) {
                            previewPlace = place
                        }
                    },

                    viewModel: searchViewModel
                )
                .transition(
                    .move(edge: .leading)
                    .combined(with: .opacity)
                )
                .zIndex(0)
            }
        }
        .clipped()
    }
}

#Preview {
    PlaceSearchFlowView()
        .environment(AppState())
}

