//
//  ProfitabilityView.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import SwiftUI
import Charts

struct ProfitabilityView: View {

    let place: Place

    @Environment(AppState.self) private var appState

    @State private var viewModel =
        ProfitabilityViewModel()

    @State private var retryCount = 0

    @FocusState private var focusedField: Field?

    private enum Field: Hashable {

        case cost
        case salePrice
    }

    // MARK: - Body

    var body: some View {

        @Bindable var appState = appState

        VStack(spacing: 20) {

            FeatureStatusView(
                state: viewModel.state,

                retry: {
                    retryCount += 1
                }

            ) { data in

                VStack(spacing: 20) {

                    if let result = viewModel.result {

                        installationCard(result)
                    }

                    tariffCard(data.tariff)

                    settingsSection(
                        $appState.profitabilitySettings
                    )

                    if let result = viewModel.result {

                        profitabilityCard(result)

                        distributionCard(result)

                        cumulativeGainsChart(result)

                    } else if let error =
                                viewModel.calculationError {

                        Label(
                            error,
                            systemImage:
                                "exclamationmark.triangle"
                        )
                        .font(.subheadline)
                        .foregroundStyle(.red)
                    }

                    methodSection

                    cacheInformation

                    Button {

                        retryCount += 1

                    } label: {

                        Label(
                            "Actualiser les données",
                            systemImage: "arrow.clockwise"
                        )
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
            }

            sourcesSection
        }
        .task(id: retryCount) {

            await viewModel.load(

                for: place,

                installation: appState.solarInstallation,

                settings: appState.profitabilitySettings
            )
        }
        .onChange(
            of: appState.solarInstallation
        ) { _, value in

            viewModel.updateParameters(

                installation: value,

                settings: appState.profitabilitySettings
            )
        }
        .onChange(
            of: appState.profitabilitySettings
        ) { _, value in

            viewModel.updateParameters(

                installation: appState.solarInstallation,

                settings: value
            )
        }
    }

    // MARK: - Installation photovoltaïque

    private func installationCard(
        _ result: ProfitabilityResult
    ) -> some View {

        GroupBox("Installation photovoltaïque") {

            VStack(alignment: .leading, spacing: 12) {

                informationRow(

                    title: "Puissance installée",

                    value: result.installedPower,

                    unit: "kWc"
                )

                informationRow(

                    title: "Production annuelle",

                    value: result.annualProduction,

                    unit: "kWh"
                )

                Divider()

                Label(
                    "Paramètres partagés avec l’onglet Solaire.",
                    systemImage: "link"
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            .padding(.vertical, 8)
        }
    }

    // MARK: - Tarif CRE

    private func tariffCard(
        _ tariff: ElectricityTariff
    ) -> some View {

        GroupBox("Tarif de l’électricité") {

            VStack(alignment: .leading, spacing: 10) {

                HStack {

                    Text(
                        "\(tariff.pricePerKWh, specifier: "%.4f") €/kWh"
                    )
                    .font(.title2.bold())
                    .foregroundStyle(.green)

                    Spacer()

                    Image(systemName: "bolt.fill")
                        .foregroundStyle(.yellow)
                        .font(.title2)
                }

                Text(
                    "Tarif réglementé TTC — Option Base \(tariff.subscribedPower) kVA"
                )
                .font(.subheadline)

                Text(
                    "En vigueur depuis le \(viewModel.formattedDate(tariff.startDate))"
                )
                .font(.caption)
                .foregroundStyle(.secondary)

                Text(
                    "Tarif français utilisé comme référence, même pour un lieu situé hors de France."
                )
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            .padding(.vertical, 8)
            .frame(
                maxWidth: .infinity,
                alignment: .leading
            )
        }
    }

    // MARK: - Hypothèses économiques

    private func settingsSection(
        _ settings: Binding<ProfitabilitySettings>
    ) -> some View {

        GroupBox("Hypothèses économiques") {

            VStack(alignment: .leading, spacing: 20) {

                // Coût de l'installation

                Text("Coût de l’installation")
                    .font(.headline)

                if settings.wrappedValue.installationCost == nil {

                    if let cost = viewModel.estimatedCost {

                        Text(
                            cost,
                            format: .currency(code: "EUR")
                        )
                        .font(.title2.bold())

                        Text(
                            "Estimation : \(EconomicConstants.installationCostPerKWp, specifier: "%.0f") €/kWc"
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)

                        Button("Saisir mon devis") {

                            settings.wrappedValue
                                .installationCost = cost
                        }
                        .buttonStyle(.bordered)
                    }

                } else {

                    HStack {

                        TextField(

                            "Coût du devis",

                            value: Binding(

                                get: {
                                    settings.wrappedValue
                                        .installationCost ?? 0
                                },

                                set: {
                                    settings.wrappedValue
                                        .installationCost = $0
                                }
                            ),

                            format: .number
                        )
                        .keyboardType(.decimalPad)
                        .textFieldStyle(.roundedBorder)
                        .focused(
                            $focusedField,
                            equals: .cost
                        )

                        Text("€")
                    }

                    Button("Utiliser le coût estimé") {

                        focusedField = nil

                        settings.wrappedValue
                            .installationCost = nil
                    }
                    .buttonStyle(.bordered)
                }

                Divider()

                // Autoconsommation

                VStack(alignment: .leading, spacing: 8) {

                    HStack {

                        Text("Taux d’autoconsommation")

                        Spacer()

                        Text(
                            settings.wrappedValue.selfConsumptionRate,

                            format: .percent.precision(
                                .fractionLength(0)
                            )
                        )
                        .bold()
                    }

                    Slider(
                        value: settings.selfConsumptionRate,
                        in: 0...1,
                        step: 0.01
                    )

                    Text(
                        "Part de l’électricité produite consommée directement dans le logement."
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                Divider()

                // Tarif de revente

                VStack(alignment: .leading, spacing: 8) {

                    Text("Tarif de revente du surplus")

                    HStack {

                        TextField(

                            "Tarif de revente",

                            value: settings.surplusSalePrice,

                            format: .number.precision(
                                .fractionLength(0...4)
                            )
                        )
                        .keyboardType(.decimalPad)
                        .textFieldStyle(.roundedBorder)
                        .focused(
                            $focusedField,
                            equals: .salePrice
                        )

                        Text("€/kWh")
                    }

                    Text(
                        "Référence indicative du \(EconomicConstants.surplusTariffDate) : \(EconomicConstants.surplusSalePrice, specifier: "%.3f") €/kWh."
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)

                    Text(
                        "À adapter selon votre contrat et les conditions d’éligibilité."
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                if focusedField != nil {

                    Button("Valider") {

                        focusedField = nil
                    }
                    .buttonStyle(.borderedProminent)
                    .frame(
                        maxWidth: .infinity,
                        alignment: .trailing
                    )
                }

                Button {

                    focusedField = nil

                    settings.wrappedValue =
                        ProfitabilitySettings()

                } label: {

                    Label(
                        "Réinitialiser les hypothèses",
                        systemImage: "arrow.counterclockwise"
                    )
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            .padding(.vertical, 8)
        }
    }

    // MARK: - Résultat économique

    private func profitabilityCard(
        _ result: ProfitabilityResult
    ) -> some View {

        GroupBox("Rentabilité estimée") {

            VStack(alignment: .leading, spacing: 18) {

                ViewThatFits(in: .horizontal) {

                    HStack {

                        annualGainView(result)

                        Spacer(minLength: 20)

                        paybackView(result)
                    }

                    VStack(alignment: .leading, spacing: 16) {

                        annualGainView(result)

                        paybackView(result)
                    }
                }

                Divider()

                informationRow(

                    title: "Économies sur la facture",

                    value: result.annualSavings,

                    unit: "€/an"
                )

                informationRow(

                    title: "Revenus du surplus",

                    value: result.annualSaleRevenue,

                    unit: "€/an"
                )

                informationRow(

                    title: "Investissement initial",

                    value: result.installationCost,

                    unit: "€"
                )

                if let years = result.paybackYears {

                    if years > Double(
                        EconomicConstants.simulationYears
                    ) {

                        Label(

                            "L’investissement n’est pas amorti sur la durée simulée.",

                            systemImage: "info.circle"
                        )
                        .font(.caption)
                        .foregroundStyle(.orange)
                    }

                } else {

                    Text(
                        "Aucun retour sur investissement avec ces hypothèses."
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
            }
            .padding(.vertical, 8)
        }
    }

    private func annualGainView(
        _ result: ProfitabilityResult
    ) -> some View {

        VStack(alignment: .leading, spacing: 5) {

            Text("Gain annuel")
                .font(.caption)
                .foregroundStyle(.secondary)

            Text(
                result.annualGain,
                format: .currency(code: "EUR")
            )
            .font(.title.bold())
            .foregroundStyle(.green)

            Text("par an")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func paybackView(
        _ result: ProfitabilityResult
    ) -> some View {

        VStack(alignment: .leading, spacing: 5) {

            Text("Temps de retour")
                .font(.caption)
                .foregroundStyle(.secondary)

            if let years = result.paybackYears {

                Text(
                    "\(years, specifier: "%.1f") ans"
                )
                .font(.title.bold())

            } else {

                Text("Non atteint")
                    .font(.headline)
            }
        }
    }

    // MARK: - Répartition énergétique

    private func distributionCard(
        _ result: ProfitabilityResult
    ) -> some View {

        GroupBox("Répartition de la production") {

            VStack(alignment: .leading, spacing: 15) {

                if result.annualProduction > 0 {

                    ProgressView(
                        value: appState.profitabilitySettings
                            .selfConsumptionRate
                    )
                    .tint(.green)
                }

                Label(
                    "Autoconsommation",
                    systemImage: "house.fill"
                )
                .foregroundStyle(.green)

                informationRow(

                    title: "Énergie consommée",

                    value: result.selfConsumedEnergy,

                    unit: "kWh/an"
                )

                Divider()

                Label(
                    "Surplus injecté",
                    systemImage: "bolt.horizontal.circle.fill"
                )
                .foregroundStyle(.orange)

                informationRow(

                    title: "Énergie revendue",

                    value: result.surplusEnergy,

                    unit: "kWh/an"
                )
            }
            .padding(.vertical, 8)
        }
    }

    // MARK: - Graphique des gains cumulés

    private func cumulativeGainsChart(
        _ result: ProfitabilityResult
    ) -> some View {

        VStack(alignment: .leading, spacing: 15) {

            Text("Évolution des gains cumulés")
                .font(.headline)

            Chart {

                ForEach(result.cumulativeGains) { item in

                    AreaMark(

                        x: .value("Année", item.year),

                        y: .value(
                            "Gains cumulés",
                            item.cumulativeGain
                        )
                    )
                    .foregroundStyle(
                        Color.green.opacity(0.10)
                    )

                    LineMark(

                        x: .value("Année", item.year),

                        y: .value(
                            "Gains cumulés",
                            item.cumulativeGain
                        )
                    )
                    .foregroundStyle(.green)
                    .lineStyle(
                        StrokeStyle(lineWidth: 3)
                    )
                }

                RuleMark(

                    y: .value(
                        "Investissement",
                        result.installationCost
                    )
                )
                .foregroundStyle(.red)
                .lineStyle(
                    StrokeStyle(
                        lineWidth: 2,
                        dash: [5, 4]
                    )
                )

                if let years = result.paybackYears,

                   years <= Double(
                    EconomicConstants.simulationYears
                   ) {

                    PointMark(

                        x: .value("Année", years),

                        y: .value(
                            "Investissement",
                            result.installationCost
                        )
                    )
                    .foregroundStyle(.green)
                    .symbolSize(65)
                }
            }
            .chartXScale(
                domain: 0...Double(EconomicConstants.simulationYears)
            )
            .chartXAxisLabel("Années")
            .chartYAxisLabel("€")
            .frame(height: 260)

            Label(
                "Gains cumulés",
                systemImage: "chart.line.uptrend.xyaxis"
            )
            .foregroundStyle(.green)

            Label(
                "Investissement initial",
                systemImage: "minus"
            )
            .foregroundStyle(.red)

            Text(
                "Projection théorique à prix et production constants."
            )
            .font(.caption)
            .foregroundStyle(.secondary)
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

    // MARK: - Méthode de calcul

    private var methodSection: some View {

        DisclosureGroup("Méthode de calcul") {

            VStack(alignment: .leading, spacing: 12) {

                Text(
                    "Économies = énergie autoconsommée × prix d’achat"
                )
                .bold()

                Text(
                    "Revenus = surplus injecté × tarif de revente"
                )
                .bold()

                Text(
                    "Gain annuel = économies + revenus"
                )
                .bold()

                Text(
                    "Temps de retour = investissement / gain annuel"
                )
                .bold()

                Divider()

                Text(
                    """
                    Le calcul utilise un tarif réglementé français TTC, en option Base 6 kVA.

                    Le coût de référence est de 2 500 €/kWc. Le devis réel peut être saisi à la place de cette estimation.

                    Le tarif de revente est une hypothèse modifiable, et non une garantie contractuelle.

                    La production, les prix et les revenus sont supposés constants sur toute la simulation.

                    L’abonnement électrique, les aides, les frais d’entretien, le financement, la fiscalité, l’inflation et le vieillissement des panneaux ne sont pas pris en compte.

                    Le maintien du tarif de revente au-delà de la durée du contrat n’est pas garanti.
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

            viewModel.isSolarFromCache
                ? "Données solaires provenant du cache local"
                : "Données solaires récupérées depuis NASA POWER",

            systemImage: viewModel.isSolarFromCache
                ? "internaldrive"
                : "globe"
        )
        .font(.caption)
        .foregroundStyle(.secondary)
    }

    // MARK: - Sources

    private var sourcesSection: some View {

        VStack(alignment: .leading, spacing: 4) {

            DataSourceView(

                name: "NASA POWER",

                url: "https://power.larc.nasa.gov/"
            )

            DataSourceView(

                name: "CRE – Tarif réglementé Option Base",

                url: "https://www.cre.fr/fileadmin/Documents/Open_data/Marches_de_detail/Option_Base.csv"
            )

            DataSourceView(

                name: "Légifrance – Référence tarifaire S21",

                url: EconomicConstants.surplusTariffSource
            )
        }
        .frame(
            maxWidth: .infinity,
            alignment: .leading
        )
    }
}
