//
//  FireView.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import SwiftUI
import Charts

struct FireView: View {

    let place: Place

    @State private var viewModel = FireViewModel()

    @State private var searchID: UUID?

    // MARK: - Body

    var body: some View {

        @Bindable var viewModel = viewModel

        VStack(spacing: 20) {

            searchSection(viewModel: viewModel)

            resultSection

            methodSection

            DataSourceView(
                name: "NASA FIRMS – VIIRS NOAA-20",
                url: "https://firms.modaps.eosdis.nasa.gov/"
            )
        }
        .task(id: searchID) {

            guard let requestID = searchID else {
                return
            }

            await viewModel.search(for: place)

            if searchID == requestID,
               !Task.isCancelled {

                searchID = nil
            }
        }
        .onChange(of: viewModel.startDate) { _, _ in

            viewModel.resetResult()
        }
        .onChange(of: viewModel.endDate) { _, _ in

            viewModel.resetResult()
        }
        .onChange(of: viewModel.radiusKm) { _, _ in

            viewModel.resetResult()
        }
        .onDisappear {

            if viewModel.isLoading {

                cancelSearch()
            }
        }
        .environment(
            \.timeZone,
            FIRMSDate.calendar.timeZone
        )
        .environment(
            \.calendar,
            FIRMSDate.calendar
        )
    }

    // MARK: - Actions

    private func startSearch() {

        guard viewModel.canSearch else {
            return
        }

        searchID = UUID()
    }

    private func cancelSearch() {

        searchID = nil

        viewModel.resetResult()
    }

    // MARK: - Paramètres de recherche

    private func searchSection(
        viewModel: FireViewModel
    ) -> some View {

        @Bindable var viewModel = viewModel

        return GroupBox("Paramètres de recherche") {

            VStack(alignment: .leading, spacing: 18) {

                DatePicker(
                    "Date de début",

                    selection: $viewModel.startDate,

                    in: ...FIRMSDate.startOfDay(Date()),

                    displayedComponents: .date
                )
                .disabled(viewModel.isLoading)

                DatePicker(
                    "Date de fin",

                    selection: $viewModel.endDate,

                    in: ...FIRMSDate.startOfDay(Date()),

                    displayedComponents: .date
                )
                .disabled(viewModel.isLoading)

                Text("Dates exprimées en UTC.")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Divider()

                HStack {

                    Text("Distance de recherche")

                    Spacer()

                    Text(
                        "\(viewModel.radiusKm, specifier: "%.0f") km"
                    )
                    .bold()
                }

                Slider(
                    value: $viewModel.radiusKm,
                    in: 10...200,
                    step: 10
                )
                .disabled(viewModel.isLoading)

                Text(
                    "Zone rectangulaire autour du lieu sélectionné."
                )
                .font(.caption)
                .foregroundStyle(.secondary)

                Divider()

                if viewModel.selectedDayCount > 0 {

                    Label(

                        "\(viewModel.selectedDayCount) jour(s) sélectionné(s)",

                        systemImage: "calendar"
                    )
                    .font(.subheadline)
                }

                if viewModel.selectedDayCount == 0 {

                    Text(
                        "La date de début doit précéder ou être égale à la date de fin."
                    )
                    .font(.caption)
                    .foregroundStyle(.red)

                } else if viewModel.selectedDayCount
                            > FireQueryPlanner.maximumPeriodDays {

                    Text(
                        "La période ne peut pas dépasser 366 jours."
                    )
                    .font(.caption)
                    .foregroundStyle(.red)
                }

                if viewModel.isLoading {

                    Button(role: .cancel) {

                        cancelSearch()

                    } label: {

                        Label(
                            "Annuler la recherche",
                            systemImage: "xmark.circle"
                        )
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)

                } else {

                    Button {

                        startSearch()

                    } label: {

                        Label(
                            "Rechercher les détections",
                            systemImage: "magnifyingglass"
                        )
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(!viewModel.canSearch)
                }
            }
            .padding(.vertical, 8)
        }
    }

    // MARK: - Résultats

    @ViewBuilder
    private var resultSection: some View {

        if case .idle = viewModel.state {

            ContentUnavailableView(

                "Rechercher des détections",

                systemImage: "flame",

                description: Text(
                    "Choisissez une période et une distance, puis lancez la recherche."
                )
            )
            .padding(.vertical, 20)

        } else {

            FeatureStatusView(

                state: viewModel.state,

                retry: {
                    startSearch()
                }

            ) { analysis in

                VStack(spacing: 20) {

                    searchSummary(analysis)

                    confidenceFilterSection

                    statisticsSection(
                        analysis.statistics
                    )

                    if analysis.statistics.totalDetections == 0 {

                        if viewModel.originalDetectionCount == 0 {

                            ContentUnavailableView(

                                "Aucune détection thermique",

                                systemImage: "map",

                                description: Text(
                                    "Aucune détection enregistrée dans les données reçues pour cette zone et cette période."
                                )
                            )

                        } else {

                            ContentUnavailableView {

                                Label(
                                    "Aucune détection retenue",
                                    systemImage: "line.3.horizontal.decrease.circle"
                                )

                            } description: {

                                Text(
                                    "Aucune détection ne correspond aux niveaux de confiance sélectionnés."
                                )

                            } actions: {

                                Button("Réinitialiser les filtres") {

                                    viewModel.selectAllConfidenceLevels()
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                    }

                    FireMapView(
                        place: place,
                        analysis: analysis
                    )
                    .id(analysis.id)

                    if analysis.statistics.totalDetections > 0 {

                        dailyChart(
                            analysis.statistics
                        )

                        confidenceSection(
                            analysis.statistics
                        )
                    }

                    sourceInformation(analysis)
                }
            }
        }
    }

    // MARK: - Résumé de la recherche

    private func searchSummary(
        _ analysis: FireAnalysis
    ) -> some View {

        VStack(alignment: .leading, spacing: 5) {

            Text("Résultats de la recherche")
                .font(.headline)

            Text(
                "\(viewModel.formattedDate(analysis.startDate)) – \(viewModel.formattedDate(analysis.endDate))"
            )
            .font(.subheadline)

            Text(
                "Distance : \(analysis.radiusKm, specifier: "%.0f") km"
            )
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Statistiques

    private func statisticsSection(
        _ statistics: FireStatistics
    ) -> some View {

        LazyVGrid(

            columns: [

                GridItem(
                    .adaptive(minimum: 145),
                    spacing: 12
                )
            ],

            spacing: 12

        ) {

            statisticCard(

                title: "Détections thermiques",

                value: String(
                    statistics.totalDetections
                ),

                icon: "flame.fill",

                color: .red
            )

            statisticCard(

                title: "FRP maximale",

                value: statistics.maximumFRP.map {

                    String(
                        format: "%.1f MW",
                        locale: Locale(identifier: "fr_FR"),
                        $0
                    )

                } ?? "Indisponible",

                icon: "bolt.fill",

                color: .orange
            )

            statisticCard(

                title: "Jour le plus actif",

                value: statistics.mostActiveDay.map {

                    viewModel.formattedDate($0.date)

                } ?? "Aucun",

                subtitle: statistics.mostActiveDay.map {

                    "\($0.count) détections"

                },

                icon: "calendar",

                color: .red
            )

            statisticCard(

                title: "Jours avec détections",

                value:
                    "\(statistics.activeDays) / \(statistics.totalDays)",

                icon: "calendar.badge.clock",

                color: .orange
            )
        }
    }

    private func statisticCard(
        title: String,
        value: String,
        subtitle: String? = nil,
        icon: String,
        color: Color
    ) -> some View {

        VStack(alignment: .leading, spacing: 10) {

            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(color)

            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)

            Text(value)
                .font(.title2.bold())
                .foregroundStyle(color)
                .minimumScaleFactor(0.6)

            if let subtitle {

                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(
            maxWidth: .infinity,
            minHeight: 125,
            alignment: .leading
        )
        .padding(12)
        .background(

            Color(.secondarySystemGroupedBackground),

            in: RoundedRectangle(
                cornerRadius: 14
            )
        )
    }

    // MARK: - Graphique journalier

    private func dailyChart(
        _ statistics: FireStatistics
    ) -> some View {

        VStack(alignment: .leading, spacing: 12) {

            Text("Détections par jour")
                .font(.headline)

            Chart(statistics.dailyCounts) { item in

                BarMark(

                    x: .value(
                        "Date",
                        item.date,
                        unit: .day,
                        calendar: FIRMSDate.calendar
                    ),

                    y: .value(
                        "Détections",
                        item.count
                    )
                )
                .foregroundStyle(

                    item.date == statistics.mostActiveDay?.date

                        ? Color.red

                        : Color.orange
                )
            }
            .chartXAxis {

                AxisMarks(
                    values: .automatic(desiredCount: 4)
                ) { value in

                    AxisGridLine()

                    AxisTick()

                    if let date = value.as(Date.self) {

                        AxisValueLabel {

                            Text(
                                String(
                                    viewModel.formattedDate(date)
                                        .prefix(5)
                                )
                            )
                        }
                    }
                }
            }
            .chartYAxisLabel("Détections")
            .chartXAxisLabel("Date UTC")
            .frame(height: 240)

            Label(

                "Jour le plus actif",

                systemImage: "square.fill"
            )
            .font(.caption)
            .foregroundStyle(.red)
        }
    }

    // MARK: - Niveaux de confiance

    private func confidenceSection(
        _ statistics: FireStatistics
    ) -> some View {

        GroupBox("Niveaux de confiance retenus") {

            VStack(alignment: .leading, spacing: 18) {

                ForEach(statistics.confidenceCounts) { item in

                    VStack(alignment: .leading, spacing: 6) {

                        HStack {

                            Text(item.level.rawValue)

                            Spacer()

                            Text(
                                "\(item.count) détections"
                            )
                            .font(.subheadline)
                            .foregroundStyle(.secondary)

                            Text(
                                item.fraction,
                                format: .percent.precision(
                                    .fractionLength(1)
                                )
                            )
                            .bold()
                        }

                        ProgressView(value: item.fraction)
                            .tint(
                                confidenceColor(item.level)
                            )
                    }
                }
            }
            .padding(.vertical, 8)
        }
    }

    private func confidenceColor(
        _ level: FireConfidence
    ) -> Color {

        switch level {

        case .low:
            return .yellow

        case .nominal:
            return .orange

        case .high:
            return .red

        case .unknown:
            return .gray
        }
    }

    // MARK: - Informations sur les données

    private func sourceInformation(
        _ analysis: FireAnalysis
    ) -> some View {

        GroupBox("Informations sur les données") {

            VStack(alignment: .leading, spacing: 12) {

                ForEach(
                    analysis.searchResult.sources,
                    id: \.self
                ) { source in

                    Label(
                        source.displayName,
                        systemImage: "globe"
                    )
                }

                Divider()

                LabeledContent(

                    "Requêtes Area",

                    value: String(
                        analysis.searchResult.requestCount
                    )
                )

                LabeledContent(

                    "Rectangles",

                    value: String(
                        analysis.searchResult.boundingBoxes.count
                    )
                )
            }
            .font(.subheadline)
            .padding(.vertical, 8)
        }
    }

    // MARK: - Méthode et limites

    private var methodSection: some View {

        DisclosureGroup("Méthode et limites") {

            VStack(alignment: .leading, spacing: 12) {

                Text(
                    """
                    Une détection thermique correspond à une anomalie détectée par satellite, et non nécessairement à un incendie distinct.

                    Un même incendie peut produire plusieurs détections, et certaines anomalies thermiques peuvent avoir d’autres origines.
                    """
                )

                Divider()

                Text(
                    """
                    Les données proviennent du capteur VIIRS de NOAA-20, dont la résolution nominale est de 375 mètres.

                    Les données Standard Processing sont privilégiées lorsqu’elles sont disponibles. Les données Near Real-Time sont utilisées pour les autres dates couvertes.
                    """
                )

                Divider()

                Text(
                    """
                    La FRP (Fire Radiative Power) est exprimée en mégawatts.

                    Les statistiques portent sur la totalité des détections reçues dans la zone rectangulaire.

                    La carte est limitée à 300 points pour préserver la fluidité de l’interface.
                    """
                )

                Divider()

                Text(
                    """
                    Les nuages, les passages des satellites et les données manquantes peuvent limiter les observations.

                    L’absence de détection ne garantit pas l’absence d’incendie.

                    Cette application n’est pas un système d’alerte incendie en temps réel.
                    """
                )
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
            .padding(.vertical, 8)
        }
    }
    
    // MARK: - Filtres de confiance

    private var confidenceFilterSection: some View {

        GroupBox("Filtrer par niveau de confiance") {

            VStack(alignment: .leading, spacing: 15) {

                ForEach(
                    FireConfidence.allCases,
                    id: \.self
                ) { level in

                    Toggle(

                        isOn: Binding(

                            get: {

                                viewModel.isConfidenceSelected(
                                    level
                                )
                            },

                            set: { value in

                                viewModel.setConfidence(

                                    level,

                                    isIncluded: value
                                )
                            }
                        )

                    ) {

                        HStack {

                            Circle()
                                .fill(confidenceColor(level))
                                .frame(
                                    width: 10,
                                    height: 10
                                )

                            Text(level.rawValue)

                            Spacer()

                            Text(
                                "\(viewModel.originalCount(for: level))"
                            )
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        }
                    }
                    .tint(.green)
                }

                Divider()

                ViewThatFits(in: .horizontal) {

                    HStack {

                        selectAllButton

                        deselectAllButton
                    }

                    VStack(spacing: 10) {

                        selectAllButton

                        deselectAllButton
                    }
                }

                Text(
                    "\(viewModel.filteredDetectionCount) détections retenues sur \(viewModel.originalDetectionCount)."
                )
                .font(.subheadline)
                .bold()

                Text(
                    "Les filtres sont appliqués sans nouvelle requête NASA FIRMS."
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            .padding(.vertical, 8)
        }
    }

    private var selectAllButton: some View {

        Button("Tout sélectionner") {

            viewModel.selectAllConfidenceLevels()
        }
        .buttonStyle(.bordered)
        .frame(maxWidth: .infinity)
    }

    private var deselectAllButton: some View {

        Button("Tout désélectionner") {

            viewModel.deselectAllConfidenceLevels()
        }
        .buttonStyle(.bordered)
        .frame(maxWidth: .infinity)
    }

}
