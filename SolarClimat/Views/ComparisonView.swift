//
//  ComparisonView.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import SwiftUI
import Charts


struct ComparisonView: View {

    @Environment(AppState.self) private var appState

    @Environment(\.dismiss) private var dismiss

    let viewModel: ComparisonViewModel

    @State private var refreshRequested = false

    @State private var placePicker: PlacePicker?

    @State private var comparisonID: UUID?

    private enum PlacePicker: Identifiable {

        case search(ComparisonSlot)
        case map(ComparisonSlot)

        var id: String {

            switch self {

            case .search(let slot):
                return "search-\(slot.rawValue)"

            case .map(let slot):
                return "map-\(slot.rawValue)"
            }
        }
    }

    init(viewModel: ComparisonViewModel) {

        self.viewModel = viewModel
    }


    // MARK: - Body

    var body: some View {

        NavigationStack {

            ScrollView {

                VStack(spacing: 20) {

                    placesSection

                    compareButton

                    resultSection

                    DataSourceView(

                        name: "NASA POWER",

                        url: "https://power.larc.nasa.gov/"
                    )

                    DataSourceView(

                        name: "CRE",

                        url: "https://www.cre.fr/"
                    )
                }
                .frame(maxWidth: 700)
                .padding()
                .frame(maxWidth: .infinity)
            }
            .navigationTitle("Comparer deux lieux")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {

                ToolbarItem(
                    placement: .topBarTrailing
                ) {

                    Button("Fermer") {

                        if viewModel.isLoading {

                            cancelComparison()
                        }

                        dismiss()
                    }
                }
            }
        }
        .sheet(item: $placePicker) { picker in

            switch picker {

            case .search(let slot):

                ComparisonPlaceSearchView { place in

                    viewModel.select(
                        place,
                        for: slot
                    )

                    placePicker = nil
                }

            case .map(let slot):

                MapPickerView(

                    initialPlace:
                        viewModel.place(for: slot)
                        ?? appState.selectedPlace,

                    onConfirm: { place in

                        viewModel.select(
                            place,
                            for: slot
                        )
                    }
                )
            }
        }
        .task(id: comparisonID) {

            guard let requestID = comparisonID else {
                return
            }

            await viewModel.compare(

                installation:
                    appState.solarInstallation,

                settings:
                    appState.profitabilitySettings,

                forceRefresh:
                    refreshRequested
            )

            if comparisonID == requestID,

               !Task.isCancelled {

                comparisonID = nil
            }
        }
        .onDisappear {

            if viewModel.isLoading {

                cancelComparison()
            }
        }
    }

    // MARK: - Sélection des lieux

    private var placesSection: some View {

        ViewThatFits(in: .horizontal) {

            HStack(alignment: .top, spacing: 12) {

                placeCard(
                    slot: .a,
                    color: .blue
                )

                placeCard(
                    slot: .b,
                    color: .green
                )
            }

            VStack(spacing: 12) {

                placeCard(
                    slot: .a,
                    color: .blue
                )

                placeCard(
                    slot: .b,
                    color: .green
                )
            }
        }
        .disabled(viewModel.isLoading)
    }

    
    private func placeCard(
        slot: ComparisonSlot,
        color: Color
    ) -> some View {

        Menu {

            // Recherche par nom

            Button {

                placePicker = .search(slot)

            } label: {

                Label(
                    "Rechercher un lieu",
                    systemImage: "magnifyingglass"
                )
            }

            // Sélection sur la carte

            Button {

                placePicker = .map(slot)

            } label: {

                Label(
                    "Choisir sur la carte",
                    systemImage: "map"
                )
            }

            // Lieu actuellement sélectionné

            if let currentPlace = appState.selectedPlace {

                Button {

                    viewModel.select(
                        currentPlace,
                        for: slot
                    )

                } label: {

                    Label(
                        "Lieu actuel",
                        systemImage: "location.fill"
                    )
                }
            }

            // Favoris

            if !appState.favorites.isEmpty {

                Section("Favoris") {

                    ForEach(appState.favorites) { place in

                        Button {

                            viewModel.select(
                                place,
                                for: slot
                            )

                        } label: {

                            Label(
                                place.name,
                                systemImage: "star"
                            )
                        }
                    }
                }
            }

        } label: {

            // Toute la carte devient interactive

            VStack(alignment: .leading, spacing: 12) {

                HStack {

                    Text(slot.title)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)

                    Spacer()

                    Image(systemName: "chevron.down")
                        .font(.caption.bold())
                        .foregroundStyle(.secondary)
                }

                Image(systemName: "mappin.circle.fill")
                    .font(.title)
                    .foregroundStyle(color)

                if let place = viewModel.place(for: slot) {

                    Text(place.name)
                        .font(.title2.bold())
                        .foregroundStyle(.primary)
                        .lineLimit(2)

                    Text(place.displayName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(3)

                } else {

                    Text("Aucun lieu")
                        .font(.title3.bold())
                        .foregroundStyle(.primary)

                    Text("Sélectionnez un lieu")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer(minLength: 0)
            }
            .frame(
                minWidth: 115,
                maxWidth: .infinity,
                minHeight: 140,
                alignment: .leading
            )
            .padding(16)
            .background(

                Color(.secondarySystemGroupedBackground),

                in: RoundedRectangle(
                    cornerRadius: 16
                )
            )
            .overlay {

                RoundedRectangle(cornerRadius: 16)
                    .strokeBorder(
                        color.opacity(0.25),
                        lineWidth: 1
                    )
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Modifier \(slot.title)")
    }


    // MARK: - Actions

    private func startComparison(
        forceRefresh: Bool = false
    ) {

        guard viewModel.canCompare,

              comparisonID == nil else {

            return
        }

        refreshRequested = forceRefresh

        comparisonID = UUID()
    }

    private func cancelComparison() {

        comparisonID = nil

        viewModel.cancelComparison()
    }

    
    private var compareButton: some View {

        VStack(spacing: 10) {

            if viewModel.areSamePlace {

                Label(

                    "Veuillez sélectionner deux lieux différents.",

                    systemImage: "exclamationmark.triangle"
                )
                .font(.caption)
                .foregroundStyle(.orange)
            }

            if viewModel.isLoading {

                Button(role: .cancel) {

                    cancelComparison()

                } label: {

                    Label(

                        "Annuler la comparaison",

                        systemImage: "xmark.circle"
                    )
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

            } else {

                Button {

                    startComparison(
                        forceRefresh: viewModel.hasResult
                    )

                } label: {

                    Label(

                        viewModel.hasResult
                            ? "Actualiser la comparaison"
                            : "Comparer les deux lieux",

                        systemImage: viewModel.hasResult
                            ? "arrow.clockwise"
                            : "arrow.left.arrow.right"
                    )
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(
                    !viewModel.canCompare
                    || comparisonID != nil
                )
            }
        }
    }

    

    // MARK: - Résultats

    @ViewBuilder
    private var resultSection: some View {

        if case .idle = viewModel.state {

            ContentUnavailableView(

                "Comparer deux lieux",

                systemImage: "chart.bar.xaxis",

                description: Text(

                    "Sélectionnez deux lieux pour comparer leur climat et leur potentiel photovoltaïque."
                )
            )

        } else {

            FeatureStatusView(

                state: viewModel.state,

                retry: {

                    startComparison(
                        forceRefresh: refreshRequested
                    )
                }

            ) { result in

                VStack(spacing: 20) {

                    assumptionsCard(result)

                    climateCard(result)

                    solarCard(result)

                    profitabilityCard(result)

                    methodSection
                }
            }
        }
    }

    // MARK: - Hypothèses communes

    private func assumptionsCard(
        _ result: ComparisonResult
    ) -> some View {

        GroupBox("Hypothèses communes") {

            VStack(alignment: .leading, spacing: 12) {

                LabeledContent {

                    Text(

                        "\(result.first.solar.installedPower, specifier: "%.2f") kWc"
                    )

                } label: {

                    Text("Puissance installée")
                }

                LabeledContent {

                    Text(

                        result.first.profitability.installationCost,

                        format: .currency(code: "EUR")
                    )

                } label: {

                    Text("Investissement")
                }

                LabeledContent {

                    Text(

                        result.settings.selfConsumptionRate,

                        format: .percent.precision(
                            .fractionLength(0)
                        )
                    )

                } label: {

                    Text("Autoconsommation")
                }

                LabeledContent {

                    Text(

                        "\(result.tariff.pricePerKWh, specifier: "%.4f") €/kWh"
                    )

                } label: {

                    Text("Prix d'achat TTC")
                }

                LabeledContent {

                    Text(

                        "\(result.settings.surplusSalePrice, specifier: "%.3f") €/kWh"
                    )

                } label: {

                    Text("Tarif de revente")
                }

                Divider()

                Text(

                    "Les paramètres sont repris depuis les onglets Solaire et Rentabilité."
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            .font(.subheadline)
            .padding(.vertical, 8)
        }
    }

    // MARK: - Comparaison climatique

    private func climateCard(
        _ result: ComparisonResult
    ) -> some View {

        GroupBox("Réchauffement climatique") {

            VStack(alignment: .leading, spacing: 12) {

                comparisonChart(

                    firstValue:
                        result.first.climate.warming,

                    secondValue:
                        result.second.climate.warming,

                    unit: "°C"
                )

                comparisonValues(

                    result: result,

                    firstValue: number(
                        result.first.climate.warming,
                        digits: 2
                    ) + " °C",

                    secondValue: number(
                        result.second.climate.warming,
                        digits: 2
                    ) + " °C"
                )

                Text(

                    "Comparaison des moyennes des dix premières et des dix dernières années de la série climatique."
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            .padding(.vertical, 8)
        }
    }

    // MARK: - Comparaison solaire

    private func solarCard(
        _ result: ComparisonResult
    ) -> some View {

        GroupBox("Production solaire annuelle") {

            VStack(alignment: .leading, spacing: 12) {

                comparisonChart(

                    firstValue:
                        result.first.solar.annualProduction,

                    secondValue:
                        result.second.solar.annualProduction,

                    unit: "kWh/an"
                )

                comparisonValues(

                    result: result,

                    firstValue: number(
                        result.first.solar.annualProduction
                    ) + " kWh",

                    secondValue: number(
                        result.second.solar.annualProduction
                    ) + " kWh"
                )
            }
            .padding(.vertical, 8)
        }
    }

    // MARK: - Comparaison économique

    private func profitabilityCard(
        _ result: ComparisonResult
    ) -> some View {

        GroupBox("Comparaison économique") {

            VStack(alignment: .leading, spacing: 18) {

                Text("Gain annuel")
                    .font(.headline)

                comparisonChart(

                    firstValue:
                        result.first.profitability.annualGain,

                    secondValue:
                        result.second.profitability.annualGain,

                    unit: "€/an"
                )

                comparisonValues(

                    result: result,

                    firstValue: number(
                        result.first.profitability.annualGain,
                        digits: 2
                    ) + " €",

                    secondValue: number(
                        result.second.profitability.annualGain,
                        digits: 2
                    ) + " €"
                )

                Divider()

                Text("Temps de retour")
                    .font(.headline)

                comparisonValues(

                    result: result,

                    firstValue: paybackText(
                        result.first.profitability.paybackYears
                    ),

                    secondValue: paybackText(
                        result.second.profitability.paybackYears
                    )
                )

                Text(

                    "Estimation à production et prix constants, sans inflation ni vieillissement des panneaux."
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            .padding(.vertical, 8)
        }
    }

    // MARK: - Graphique réutilisable

    private func comparisonChart(
        firstValue: Double,
        secondValue: Double,
        unit: String
    ) -> some View {

        Chart {

            BarMark(

                x: .value(unit, firstValue),

                y: .value("Lieu", "Lieu A")
            )
            .foregroundStyle(.blue)
            .cornerRadius(4)

            BarMark(

                x: .value(unit, secondValue),

                y: .value("Lieu", "Lieu B")
            )
            .foregroundStyle(.green)
            .cornerRadius(4)
        }
        .chartYScale(
            domain: ["Lieu B", "Lieu A"]
        )
        .chartXAxisLabel(unit)
        .frame(height: 130)
    }

    // MARK: - Valeurs côte à côte

    private func comparisonValues(
        result: ComparisonResult,
        firstValue: String,
        secondValue: String
    ) -> some View {

        HStack(alignment: .top, spacing: 12) {

            valueCard(

                name: result.first.place.name,

                value: firstValue,

                color: .blue
            )

            valueCard(

                name: result.second.place.name,

                value: secondValue,

                color: .green
            )
        }
    }

    private func valueCard(
        name: String,
        value: String,
        color: Color
    ) -> some View {

        VStack(alignment: .leading, spacing: 8) {

            Text(name)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text(value)
                .font(.title2.bold())
                .foregroundStyle(color)
                .minimumScaleFactor(0.5)
                .lineLimit(2)
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
        .padding(12)
        .background(

            color.opacity(0.08),

            in: RoundedRectangle(
                cornerRadius: 12
            )
        )
    }

    // MARK: - Formatage

    private func number(
        _ value: Double,
        digits: Int = 0
    ) -> String {

        value.formatted(

            .number
                .precision(.fractionLength(digits))
                .locale(Locale(identifier: "fr_FR"))
        )
    }

    private func paybackText(
        _ years: Double?
    ) -> String {

        guard let years else {
            return "Non atteint"
        }

        return number(
            years,
            digits: 1
        ) + " ans"
    }

    // MARK: - Méthode

    private var methodSection: some View {

        DisclosureGroup("Méthode de comparaison") {

            Text(
                """
                Les deux lieux sont comparés sur la même période climatique et avec les mêmes paramètres photovoltaïques et économiques.

                Les données NASA POWER déjà disponibles dans le cache local sont réutilisées.

                Le tarif réglementé français est utilisé comme référence économique pour les deux lieux, même s'ils sont situés hors de France.

                Les résultats représentent des estimations et non des garanties de production ou de rentabilité.
                """
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
            .padding(.vertical, 8)
        }
    }
}
