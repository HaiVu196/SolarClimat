//
//  ComparisonViewModelTests.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import XCTest

@testable import SolarClimat

final class ComparisonViewModelTests: XCTestCase {

    private func makeParis() -> Place {

        Place(

            name: "Paris",

            displayName: "Paris, France",

            latitude: 48.8566,

            longitude: 2.3522
        )
    }

    private func makeMarseille() -> Place {

        Place(

            name: "Marseille",

            displayName: "Marseille, France",

            latitude: 43.2965,

            longitude: 5.3698
        )
    }

    @MainActor
    func testInitialPlace() {

        let paris = makeParis()

        let viewModel = ComparisonViewModel(
            firstPlace: paris
        )

        XCTAssertEqual(
            viewModel.firstPlace,
            paris
        )

        XCTAssertNil(viewModel.secondPlace)

        XCTAssertFalse(viewModel.canCompare)
    }

    @MainActor
    func testTwoDifferentPlaces() {

        let viewModel = ComparisonViewModel()

        viewModel.select(
            makeParis(),
            for: .a
        )

        viewModel.select(
            makeMarseille(),
            for: .b
        )

        XCTAssertTrue(viewModel.canCompare)

        XCTAssertFalse(viewModel.areSamePlace)
    }

    @MainActor
    func testSamePlace() {

        let viewModel = ComparisonViewModel()

        viewModel.select(
            makeParis(),
            for: .a
        )

        viewModel.select(
            makeParis(),
            for: .b
        )

        XCTAssertTrue(viewModel.areSamePlace)

        XCTAssertFalse(viewModel.canCompare)
    }

    @MainActor
    func testCancelComparison() {

        let viewModel = ComparisonViewModel(
            firstPlace: makeParis()
        )

        viewModel.select(
            makeMarseille(),
            for: .b
        )

        viewModel.cancelComparison()

        XCTAssertFalse(viewModel.isLoading)

        XCTAssertTrue(viewModel.canCompare)

        if case .idle = viewModel.state {

            // État attendu

        } else {

            XCTFail("L'état doit être idle.")
        }
    }
}
