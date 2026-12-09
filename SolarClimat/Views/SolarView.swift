//
//  SolarView.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import SwiftUI
import Charts

struct SolarView: View {

    let place: Place

    @Environment(AppState.self) private var appState

    @State private var viewModel = SolarViewModel()

    @State private var retryCount = 0

    @FocusState private var isEditingSize: Bool

    private let monthNames = [
        "Jan", "Fév", "Mar", "Avr",
        "Mai", "Juin", "Juil", "Août",
        "Sep", "Oct", "Nov", "Déc"
    ]

    // MARK: - Body

    var body: some View {

        @Bindable var appState = appState

        VStack(spacing: 20) {

            installationSection(
                $appState.solarInstallation
            )

            FeatureStatusView(
                state: viewModel.state,
                retry: {
                    retryCount += 1
                }
            ) { resource in

                VStack(spacing: 20) {

                    if let result = viewModel.result {

                        productionCard(result)

                        monthlyChart(result)

                        Divider()

                        PVGISView(

                            place: place,

                            installedPower: result.installedPower
                        )
                        .id(result.installedPower)
                    } else if let error = viewModel.calculationError {

                        Label(
                            error,
                            systemImage: "exclamationmark.triangle"
                        )
                        .font(.subheadline)
                        .foregroundStyle(.red)
                    }

                    methodSection

                    if let period = resource.period {

                        Text("Période de référence : \(period)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    cacheInformation
                }
            }

            DataSourceView(
                name: "NASA POWER – SYN1DEG",
                url: "https://power.larc.nasa.gov/"
            )
        }
        .task(id: retryCount) {

            await viewModel.load(
                for: place,
                installation: appState.solarInstallation
            )
        }
        .onChange(of: appState.solarInstallation) { _, value in

            viewModel.updateInstallation(value)
        }
    }

    // MARK: - Installation photovoltaïque

    private func installationSection(
        _ installation: Binding<SolarInstallation>
    ) -> some View {

        GroupBox("Votre installation photovoltaïque") {

            VStack(alignment: .leading, spacing: 20) {

                Picker(
                    "Type de saisie",
                    selection: installation.mode
                ) {

                    Text("Surface (m²)")
                        .tag(SolarInstallation.InputMode.surface)

                    Text("Puissance (kWc)")
                        .tag(SolarInstallation.InputMode.power)
                }
                .pickerStyle(.segmented)

                if installation.wrappedValue.mode == .surface {

                    HStack {

                        Text("Surface des panneaux")

                        Spacer()

                        TextField(
                            "Surface",
                            value: installation.surface,
                            format: .number
                        )
                        .textFieldStyle(.roundedBorder)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 85)
                        .focused($isEditingSize)

                        Text("m²")
                    }

                    VStack(alignment: .leading) {

                        HStack {

                            Text("Rendement des modules")

                            Spacer()

                            Text(
                                installation.wrappedValue.efficiency,
                                format: .percent.precision(
                                    .fractionLength(0)
                                )
                            )
                            .bold()
                        }

                        Slider(
                            value: installation.efficiency,
                            in: 0.15...0.25,
                            step: 0.01
                        )
                    }

                } else {

                    HStack {

                        Text("Puissance crête")

                        Spacer()

                        TextField(
                            "Puissance",
                            value: installation.peakPower,
                            format: .number
                        )
                        .textFieldStyle(.roundedBorder)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 85)
                        .focused($isEditingSize)

                        Text("kWc")
                    }
                }

                if isEditingSize {

                    Button("Valider") {

                        isEditingSize = false
                    }
                    .buttonStyle(.borderedProminent)
                    .frame(
                        maxWidth: .infinity,
                        alignment: .trailing
                    )
                }

                Divider()

                VStack(alignment: .leading, spacing: 8) {

                    HStack {

                        Text("Ratio de performance (PR)")

                        Spacer()

                        Text(
                            installation.wrappedValue.performanceRatio,
                            format: .percent.precision(
                                .fractionLength(0)
                            )
                        )
                        .bold()
                    }

                    Slider(
                        value: installation.performanceRatio,
                        in: 0.60...0.95,
                        step: 0.01
                    )

                    Text(
                        "Prend en compte les pertes du système photovoltaïque."
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                Button {

                    isEditingSize = false

                    installation.wrappedValue =
                        SolarInstallation()

                } label: {

                    Label(
                        "Réinitialiser",
                        systemImage: "arrow.counterclockwise"
                    )
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            .padding(.vertical, 8)
        }
    }

    // MARK: - Production annuelle

    private func productionCard(
        _ result: SolarResult
    ) -> some View {

        GroupBox("Production annuelle estimée") {

            VStack(alignment: .leading, spacing: 16) {

                HStack {

                    VStack(alignment: .leading) {

                        Text(
                            result.annualProduction,
                            format: .number.precision(
                                .fractionLength(0)
                            )
                        )
                        .font(.largeTitle.bold())
                        .foregroundStyle(.orange)

                        Text("kWh/an")
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Image(systemName: "sun.max.fill")
                        .font(.system(size: 40))
                        .foregroundStyle(.orange)
                }

                Divider()

                informationRow(
                    title: "Puissance installée",
                    value: result.installedPower,
                    unit: "kWc"
                )

                informationRow(
                    title: "Irradiation annuelle",
                    value: result.annualIrradiation,
                    unit: "kWh/m²/an"
                )

                informationRow(
                    title: "Productible spécifique",
                    value: result.specificYield,
                    unit: "kWh/kWc/an"
                )

                informationRow(
                    title: "Production mensuelle moyenne",
                    value: result.averageMonthlyProduction,
                    unit: "kWh"
                )
            }
            .padding(.vertical, 8)
        }
    }

    // MARK: - Ligne d'information

    private func informationRow(
        title: String,
        value: Double,
        unit: String
    ) -> some View {

        ViewThatFits(in: .horizontal) {

            HStack {

                Text(title)
                    .foregroundStyle(.secondary)

                Spacer()

                Text(
                    "\(value, specifier: "%.2f") \(unit)"
                )
                .bold()
            }
            .fixedSize(horizontal: true, vertical: false)

            VStack(alignment: .leading, spacing: 4) {

                Text(title)
                    .foregroundStyle(.secondary)

                Text(
                    "\(value, specifier: "%.2f") \(unit)"
                )
                .bold()
            }
        }
        .font(.subheadline)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: - Graphique mensuel

    private func monthlyChart(
        _ result: SolarResult
    ) -> some View {

        VStack(alignment: .leading, spacing: 15) {

            Text("Production mensuelle estimée")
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
                    )
                )
                .foregroundStyle(
                    Color.orange.gradient
                )
                .cornerRadius(4)
            }
            .chartXScale(domain: monthNames)
            .chartXAxis {

                AxisMarks(
                    values: [
                        "Jan", "Mar", "Mai",
                        "Juil", "Sep", "Nov"
                    ]
                )
            }
            .chartYAxisLabel("kWh")
            .frame(height: 250)

            Text(
                "Estimation pour une année type de 365 jours."
            )
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }

    // MARK: - Méthode de calcul

    private var methodSection: some View {

        DisclosureGroup("Méthode de calcul") {

            VStack(alignment: .leading, spacing: 12) {

                Text(
                    "Puissance crête = surface × rendement × 1 kW/m²"
                )
                .bold()

                Text(
                    "Irradiation mensuelle = irradiation journalière × nombre de jours"
                )
                .bold()

                Text(
                    "Production = irradiation mensuelle × puissance crête × PR / irradiance de référence"
                )
                .bold()

                Divider()

                Text(
                    """
                    L’irradiance de référence est de 1 kW/m².

                    Le modèle utilise le rayonnement solaire reçu sur une surface horizontale, en conditions réelles de nébulosité.

                    Le rendement des modules est fixé par défaut à 20 % et le ratio de performance à 80 %.

                    L’orientation, l’inclinaison du toit, les ombrages locaux et le vieillissement des panneaux ne sont pas modélisés séparément.

                    Le résultat est une estimation, et non une garantie de production.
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
