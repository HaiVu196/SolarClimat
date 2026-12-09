//
//  ClimateView.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import SwiftUI
import Charts

struct ClimateView: View {

    let place: Place

    @State private var viewModel = ClimateViewModel()

    @State private var displayMode: DisplayMode = .graph

    @State private var retryCount = 0

    private enum DisplayMode {

        case graph
        case cards
    }

    // MARK: - Body

    var body: some View {

        VStack(spacing: 20) {

            FeatureStatusView(
                state: viewModel.state,

                retry: {
                    retryCount += 1
                }

            ) { result in

                VStack(spacing: 20) {

                    warmingCard(result)

                    temperaturesSection(result)

                    methodSection

                    cacheInformation
                }
            }

            DataSourceView(
                name: "NASA POWER – MERRA-2",
                url: "https://power.larc.nasa.gov/"
            )
        }
        .task(id: retryCount) {

            await viewModel.load(for: place)
        }
    }

    // MARK: - Réchauffement

    private func warmingCard(
        _ result: ClimateResult
    ) -> some View {

        GroupBox("Réchauffement observé") {

            VStack(alignment: .leading, spacing: 16) {

                HStack {

                    Text(
                        "\(result.warming, specifier: "%+.2f") °C"
                    )
                    .font(.largeTitle.bold())
                    .foregroundStyle(
                        result.warming >= 0
                        ? Color.orange
                        : Color.blue
                    )

                    Spacer()

                    Image(systemName: "thermometer")
                        .font(.system(size: 36))
                        .foregroundStyle(.orange)
                }

                Text(viewModel.summary(for: result))
                    .font(.subheadline)

                Divider()

                ViewThatFits(in: .horizontal) {

                    HStack {

                        firstPeriodView(result)

                        Spacer(minLength: 20)

                        lastPeriodView(result)
                    }

                    VStack(alignment: .leading, spacing: 12) {

                        firstPeriodView(result)

                        lastPeriodView(result)
                    }
                }
            }
            .padding(.vertical, 8)
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
        }
    }

    // MARK: - Périodes

    private func firstPeriodView(
        _ result: ClimateResult
    ) -> some View {

        periodView(
            period: result.firstPeriod,
            temperature: result.firstPeriodAverage,
            color: .blue
        )
    }

    private func lastPeriodView(
        _ result: ClimateResult
    ) -> some View {

        periodView(
            period: result.lastPeriod,
            temperature: result.lastPeriodAverage,
            color: .orange
        )
    }

    private func periodView(
        period: ClosedRange<Int>,
        temperature: Double,
        color: Color
    ) -> some View {

        VStack(alignment: .leading, spacing: 5) {

            Text(
                "\(String(period.lowerBound)) – \(String(period.upperBound))"
            )
            .font(.caption)
            .foregroundStyle(.secondary)

            Text("\(temperature, specifier: "%.2f") °C")
                .font(.title2.bold())
                .foregroundStyle(color)
        }
    }

    // MARK: - Températures annuelles

    private func temperaturesSection(
        _ result: ClimateResult
    ) -> some View {

        VStack(alignment: .leading, spacing: 16) {

            Text("Températures moyennes annuelles")
                .font(.headline)

            Picker(
                "Affichage",
                selection: $displayMode
            ) {

                Text("Graphique")
                    .tag(DisplayMode.graph)

                Text("Cartes")
                    .tag(DisplayMode.cards)
            }
            .pickerStyle(.segmented)

            switch displayMode {

            case .graph:

                temperatureChart(result)

            case .cards:

                temperatureCards(result)
            }

            Text(
                "\(String(result.firstPeriod.lowerBound)) – \(String(result.lastPeriod.upperBound)) · \(result.temperatures.count) années"
            )
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }

    // MARK: - Graphique

    private func temperatureChart(
        _ result: ClimateResult
    ) -> some View {

        Chart(result.temperatures) { item in

            LineMark(

                x: .value(
                    "Année",
                    item.year
                ),

                y: .value(
                    "Température (°C)",
                    item.temperature
                )
            )
            .foregroundStyle(.orange)

            PointMark(

                x: .value(
                    "Année",
                    item.year
                ),

                y: .value(
                    "Température (°C)",
                    item.temperature
                )
            )
            .foregroundStyle(.orange)
            .symbolSize(15)
        }
        .chartXScale(
            domain: result.firstPeriod.lowerBound...result.lastPeriod.upperBound
        )
        .chartYScale(
            domain: .automatic(includesZero: false)
        )
        .chartXAxis {

            AxisMarks(
                values: .automatic(desiredCount: 5)
            ) { value in

                AxisGridLine()

                AxisTick()

                if let year = value.as(Int.self) {

                    AxisValueLabel {
                        Text(String(year))
                    }
                }
            }
        }
        .chartYAxisLabel("°C")
        .chartXAxisLabel("Année")
        .frame(height: 250)
    }

    // MARK: - Cartes

    private func temperatureCards(
        _ result: ClimateResult
    ) -> some View {

        LazyVGrid(

            columns: [

                GridItem(
                    .adaptive(minimum: 100),
                    spacing: 10
                )
            ],

            spacing: 10

        ) {

            ForEach(
                result.temperatures.reversed()
            ) { item in

                VStack(spacing: 8) {

                    Text(String(item.year))
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Text(
                        "\(item.temperature, specifier: "%.2f") °C"
                    )
                    .font(.headline)
                }
                .frame(maxWidth: .infinity)
                .padding()
                .background(

                    Color(.secondarySystemGroupedBackground),

                    in: RoundedRectangle(
                        cornerRadius: 12
                    )
                )
            }
        }
    }

    // MARK: - Méthode de calcul

    private var methodSection: some View {

        DisclosureGroup("Méthode de calcul") {

            Text(
                """
                Le réchauffement est estimé en comparant la température moyenne des dix premières années avec celle des dix dernières années.

                Cette méthode permet de réduire l'influence des variations climatiques d'une année à l'autre.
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

    // MARK: - Cache

    private var cacheInformation: some View {

        Label(

            viewModel.isFromCache
                ? "Données provenant du cache local"
                : "Données récupérées depuis NASA POWER",

            systemImage: viewModel.isFromCache
                ? "internaldrive"
                : "globe"
        )
        .font(.caption)
        .foregroundStyle(.secondary)
    }
}
