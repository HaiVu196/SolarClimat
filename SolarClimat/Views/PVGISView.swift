//
//  PVGISView.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import SwiftUI
import Charts

struct PVGISView: View {

    let place: Place

    let installedPower: Double

    @State private var viewModel = PVGISViewModel()

    @State private var simulationID: UUID?

    private let monthNames = [

        "Jan", "Fév", "Mar", "Avr",

        "Mai", "Juin", "Juil", "Août",

        "Sep", "Oct", "Nov", "Déc"
    ]

    // MARK: - Body

    var body: some View {

        VStack(alignment: .leading, spacing: 20) {

            configurationSection

            resultSection

            methodSection

            DataSourceView(

                name: "PVGIS — Commission européenne",

                url: "https://re.jrc.ec.europa.eu/pvg_tools/en/"
            )
        }
        .task(id: simulationID) {

            guard let requestID = simulationID else {
                return
            }

            await viewModel.simulate(

                for: place,

                installedPower: installedPower
            )

            if simulationID == requestID,

               !Task.isCancelled {

                simulationID = nil
            }
        }
        .onChange(of: viewModel.settings) { _, _ in

            cancelSimulation()
        }
        .onDisappear {

            if simulationID != nil {

                cancelSimulation()
            }
        }
    }

    // MARK: - Configuration

    private var configurationSection: some View {

        @Bindable var viewModel = viewModel

        return GroupBox {

            VStack(alignment: .leading, spacing: 18) {

                Label(

                    "Simulation avancée — PVGIS",

                    systemImage: "sun.max.fill"
                )
                .font(.headline)
                .foregroundStyle(.orange)

                Text(

                    "Estimez votre production en fonction de l’orientation et de l’inclinaison des panneaux."
                )
                .font(.subheadline)
                .foregroundStyle(.secondary)

                LabeledContent {

                    Text(

                        "\(installedPower, specifier: "%.2f") kWc"
                    )
                    .bold()

                } label: {

                    Text("Puissance installée")
                }

                Divider()

                // Inclinaison

                HStack {

                    Text("Inclinaison")

                    Spacer()

                    Text(

                        "\(viewModel.settings.inclination, specifier: "%.0f")°"
                    )
                    .bold()
                }

                Slider(

                    value: $viewModel.settings.inclination,

                    in: 0...90,

                    step: 5
                )

                HStack {

                    Text("Horizontal")

                    Spacer()

                    Text("Vertical")
                }
                .font(.caption)
                .foregroundStyle(.secondary)

                Divider()

                // Orientation

                Picker(

                    "Orientation",

                    selection:
                        $viewModel.settings.orientation

                ) {

                    ForEach(
                        RoofOrientation.allCases,
                        id: \.self
                    ) { orientation in

                        Text(orientation.title)
                            .tag(orientation)
                    }
                }
                .pickerStyle(.menu)

                Text(

                    "Azimut PVGIS : \(viewModel.settings.orientation.rawValue)°"
                )
                .font(.caption)
                .foregroundStyle(.secondary)

                Divider()

                // Pertes

                HStack {

                    Text("Pertes du système")

                    Spacer()

                    Text(

                        "\(viewModel.settings.systemLoss, specifier: "%.0f") %"
                    )
                    .bold()
                }

                Slider(

                    value: $viewModel.settings.systemLoss,

                    in: 0...30,

                    step: 1
                )

                Text(

                    "Pertes liées notamment au câblage, à l’onduleur et aux salissures."
                )
                .font(.caption)
                .foregroundStyle(.secondary)

                Button {

                    viewModel.resetSettings()

                } label: {

                    Label(

                        "Réinitialiser les paramètres",

                        systemImage: "arrow.counterclockwise"
                    )
                }
                .buttonStyle(.bordered)
            }
            .padding(.vertical, 8)
            .disabled(simulationID != nil)

            Divider()

            simulationButton
                .padding(.top, 8)
        }
    }

    // MARK: - Actions

    private func startSimulation() {

        guard simulationID == nil,

              !viewModel.isLoading else {

            return
        }

        simulationID = UUID()
    }

    private func cancelSimulation() {

        simulationID = nil

        viewModel.resetResult()
    }

    @ViewBuilder
    private var simulationButton: some View {

        if simulationID != nil || viewModel.isLoading {

            Button {

                cancelSimulation()

            } label: {

                Label(

                    "Annuler la simulation",

                    systemImage: "xmark.circle"
                )
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)

        } else {

            Button {

                startSimulation()

            } label: {

                Label(

                    "Calculer avec PVGIS",

                    systemImage: "sun.max"
                )
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
    }

    // MARK: - Résultats

    @ViewBuilder
    private var resultSection: some View {

        if case .idle = viewModel.state {

            Text(

                "Configurez votre toiture puis lancez la simulation."
            )
            .font(.caption)
            .foregroundStyle(.secondary)

        } else {

            FeatureStatusView(

                state: viewModel.state,

                retry: {
                    startSimulation()
                }

            ) { result in

                VStack(spacing: 20) {

                    productionCard(result)

                    monthlyChart(result)
                }
            }
        }
    }

    // MARK: - Production annuelle

    private func productionCard(
        _ result: PVGISResult
    ) -> some View {

        GroupBox("Résultats PVGIS") {

            VStack(alignment: .leading, spacing: 14) {

                Text("Production annuelle estimée")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Text(

                    "\(result.annualProduction, specifier: "%.0f") kWh/an"
                )
                .font(.largeTitle.bold())
                .foregroundStyle(.orange)
                .minimumScaleFactor(0.5)

                Divider()

                LabeledContent {

                    Text(

                        "\(result.annualIrradiation, specifier: "%.0f") kWh/m²/an"
                    )

                } label: {

                    Text("Irradiation inclinée")
                }

                LabeledContent {

                    Text(

                        "\(result.specificYield, specifier: "%.0f") kWh/kWc/an"
                    )

                } label: {

                    Text("Productible")
                }

                LabeledContent(

                    "Orientation",

                    value: result.settings.orientation.title
                )

                LabeledContent(

                    "Inclinaison",

                    value:
                        "\(Int(result.settings.inclination))°"
                )

                if let database =
                    result.radiationDatabase {

                    LabeledContent(

                        "Base de données",

                        value: database
                    )
                }

                if let period =
                    result.periodDescription {

                    LabeledContent(

                        "Période climatique",

                        value: period
                    )
                }
            }
            .font(.subheadline)
            .padding(.vertical, 8)
        }
    }

    // MARK: - Production mensuelle

    
    private func monthlyChart(
        _ result: PVGISResult
    ) -> some View {

        VStack(alignment: .leading, spacing: 12) {

            Text("Production mensuelle — PVGIS")
                .font(.headline)

            Chart(result.monthlyProductions) { item in

                BarMark(

                    x: .value(
                        "Mois",
                        monthNames[item.month - 1]
                    ),

                    y: .value(
                        "Production",
                        item.production
                    ),

                    width: .ratio(0.7)
                )
                .foregroundStyle(Color.orange)
                .cornerRadius(4)
            }
            .chartXScale(domain: monthNames)
            .chartXAxis {

                AxisMarks(
                    values: [
                        "Jan", "Mar", "Mai",
                        "Juil", "Sep", "Nov"
                    ]
                ) { _ in

                    AxisGridLine()

                    AxisTick()

                    AxisValueLabel()
                }
            }
            .chartYAxisLabel("kWh")
            .frame(height: 230)
        }
    }


    // MARK: - Méthode

    private var methodSection: some View {

        DisclosureGroup("Méthode PVGIS") {

            Text(
                """
                La simulation utilise PVGIS 5.3 pour estimer la production d’une installation photovoltaïque fixe en silicium cristallin.

                La puissance installée est reprise depuis la configuration principale de l’onglet Solaire.

                Le modèle suppose des panneaux ventilés et prend en compte l’inclinaison, l’orientation, l’horizon et les pertes du système.

                Aucun Performance Ratio supplémentaire n’est appliqué à la production calculée par PVGIS.

                Cette simulation avancée est indépendante des résultats NASA POWER utilisés dans les onglets Rentabilité et Comparaison.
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
