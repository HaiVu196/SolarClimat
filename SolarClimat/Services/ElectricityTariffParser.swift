//
//  ElectricityTariffParser.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation

struct ElectricityTariffParser {

    enum ParserError: LocalizedError {

        case invalidCSV
        case invalidRow
        case tariffNotFound

        var errorDescription: String? {

            switch self {

            case .invalidCSV:
                return "Le fichier CSV de la CRE est invalide."

            case .invalidRow:
                return "Une ligne du fichier tarifaire est invalide."

            case .tariffNotFound:
                return "Aucun tarif en vigueur n’a été trouvé."
            }
        }
    }

    // MARK: - Lecture du CSV

    static func parse(
        _ csv: String
    ) throws -> [ElectricityTariff] {

        let lines = csv.split(
            whereSeparator: \.isNewline
        )

        guard let header = lines.first else {
            throw ParserError.invalidCSV
        }

        let columns = header
            .split(
                separator: ";",
                omittingEmptySubsequences: false
            )
            .map {
                String($0)
                    .replacingOccurrences(
                        of: "\u{FEFF}",
                        with: ""
                    )
                    .trimmingCharacters(in: .whitespaces)
            }

        guard let startIndex = columns.firstIndex(
            of: "DATE_DEBUT"
        ),
        let endIndex = columns.firstIndex(
            of: "DATE_FIN"
        ),
        let powerIndex = columns.firstIndex(
            of: "P_SOUSCRITE"
        ),
        let subscriptionIndex = columns.firstIndex(
            of: "PART_FIXE_TTC"
        ),
        let priceIndex = columns.firstIndex(
            of: "PART_VARIABLE_TTC"
        ) else {

            throw ParserError.invalidCSV
        }

        // Format français des dates

        let formatter = DateFormatter()

        formatter.locale = Locale(
            identifier: "fr_FR"
        )

        formatter.calendar = Calendar(
            identifier: .gregorian
        )

        formatter.timeZone = TimeZone(
            identifier: "Europe/Paris"
        )

        formatter.dateFormat = "dd/MM/yyyy"
        formatter.isLenient = false

        var tariffs: [ElectricityTariff] = []

        for line in lines.dropFirst() {

            let fields = line
                .split(
                    separator: ";",
                    omittingEmptySubsequences: false
                )
                .map {
                    String($0).trimmingCharacters(
                        in: .whitespaces
                    )
                }

            guard fields.count == columns.count else {

                throw ParserError.invalidRow
            }

            guard let startDate = formatter.date(
                from: fields[startIndex]
            ),

            let power = Int(fields[powerIndex]),

            let subscription = decimalValue(
                fields[subscriptionIndex]
            ),

            let price = decimalValue(
                fields[priceIndex]
            ) else {

                throw ParserError.invalidRow
            }

            let endDate: Date?

            if fields[endIndex].isEmpty {

                endDate = nil

            } else {

                guard let date = formatter.date(
                    from: fields[endIndex]
                ) else {

                    throw ParserError.invalidRow
                }

                endDate = date
            }

            guard power > 0,
                  subscription >= 0,
                  price >= 0 else {

                throw ParserError.invalidRow
            }

            tariffs.append(

                ElectricityTariff(

                    startDate: startDate,

                    endDate: endDate,

                    subscribedPower: power,

                    annualSubscription: subscription,

                    pricePerKWh: price
                )
            )
        }

        return tariffs
    }

    // MARK: - Conversion décimale

    private static func decimalValue(
        _ value: String
    ) -> Double? {

        guard let number = Double(
            value.replacingOccurrences(
                of: ",",
                with: "."
            )
        ),
        number.isFinite else {

            return nil
        }

        return number
    }

    // MARK: - Tarif en vigueur

    static func currentTariff(
        from tariffs: [ElectricityTariff],
        subscribedPower: Int,
        on date: Date
    ) throws -> ElectricityTariff {

        var calendar = Calendar(
            identifier: .gregorian
        )

        calendar.timeZone =
            TimeZone(identifier: "Europe/Paris")
            ?? .current

        let day = calendar.startOfDay(for: date)

        let matching = tariffs.filter { tariff in

            tariff.subscribedPower == subscribedPower

            && tariff.startDate <= day

            && (
                tariff.endDate.map { day <= $0 }
                ?? true
            )
        }

        guard let tariff = matching.max(by: {

            $0.startDate < $1.startDate

        }) else {

            throw ParserError.tariffNotFound
        }

        return tariff
    }
}
