//
//  FIRMSCSVParser.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation

struct FIRMSCSVParser {

    // MARK: - Erreurs

    enum ParserError: LocalizedError {

        case invalidCSV
        case missingColumn(String)
        case invalidRow(Int)
        case noAvailableSource

        var errorDescription: String? {

            switch self {

            case .invalidCSV:
                return "La réponse CSV de NASA FIRMS est invalide."

            case .missingColumn(let name):
                return "Colonne FIRMS manquante : \(name)."

            case .invalidRow(let line):
                return "Données FIRMS invalides à la ligne \(line)."

            case .noAvailableSource:
                return "Aucune source NOAA-20 disponible."
            }
        }
    }

    // MARK: - Structure CSV

    private struct CSVTable {

        let columns: [String]
        let rows: [[String]]

        func index(_ name: String) throws -> Int {

            guard let index = columns.firstIndex(
                of: name
            ) else {

                throw ParserError.missingColumn(name)
            }

            return index
        }
    }

    private static func readTable(
        _ csv: String
    ) throws -> CSVTable {

        let lines = csv
            .replacingOccurrences(
                of: "\u{FEFF}",
                with: ""
            )
            .split(whereSeparator: \.isNewline)
            .filter {
                !$0.trimmingCharacters(
                    in: .whitespacesAndNewlines
                ).isEmpty
            }

        guard let header = lines.first else {

            throw ParserError.invalidCSV
        }

        let columns = splitLine(String(header))
            .map { $0.lowercased() }

        let rows = lines.dropFirst().map {

            splitLine(String($0))
        }

        return CSVTable(
            columns: columns,
            rows: rows
        )
    }

    private static func splitLine(
        _ line: String
    ) -> [String] {

        line.split(
            separator: ",",
            omittingEmptySubsequences: false
        )
        .map {

            String($0)
                .trimmingCharacters(
                    in: .whitespacesAndNewlines
                )
                .trimmingCharacters(
                    in: CharacterSet(charactersIn: "\"")
                )
        }
    }

    // MARK: - Disponibilité des données

    static func parseAvailability(
        _ csv: String
    ) throws -> [FireDataAvailability] {

        let table = try readTable(csv)

        let sourceIndex = try table.index("data_id")

        let minIndex = try table.index("min_date")

        let maxIndex = try table.index("max_date")

        var availability: [FireDataAvailability] = []

        for (index, row) in table.rows.enumerated() {

            guard row.count == table.columns.count else {

                throw ParserError.invalidRow(index + 2)
            }

            // Ignorer les autres satellites

            guard let source = FireSource(
                rawValue: row[sourceIndex]
            ) else {
                continue
            }

            guard let minDate = FIRMSDate.parse(
                row[minIndex]
            ),

            let maxDate = FIRMSDate.parse(
                row[maxIndex]
            ),

            minDate <= maxDate else {

                throw ParserError.invalidRow(index + 2)
            }

            availability.append(

                FireDataAvailability(

                    source: source,

                    minDate: minDate,

                    maxDate: maxDate
                )
            )
        }

        guard !availability.isEmpty else {

            throw ParserError.noAvailableSource
        }

        return availability
    }

    // MARK: - Détections thermiques

    static func parseDetections(
        _ csv: String,
        source: FireSource
    ) throws -> [FireDetection] {

        let table = try readTable(csv)

        let latitudeIndex = try table.index("latitude")

        let longitudeIndex = try table.index("longitude")

        let dateIndex = try table.index("acq_date")

        let timeIndex = try table.index("acq_time")

        let satelliteIndex = try table.index("satellite")

        let confidenceIndex = try table.index("confidence")

        let frpIndex = try table.index("frp")

        let dayNightIndex = try table.index("daynight")

        var detections: [FireDetection] = []

        var dateCache: [String: Date] = [:]

        for (index, row) in table.rows.enumerated() {

            guard row.count == table.columns.count else {

                throw ParserError.invalidRow(index + 2)
            }

            // Coordonnées GPS

            guard let latitude = Double(
                row[latitudeIndex]
            ),

            let longitude = Double(
                row[longitudeIndex]
            ),

            latitude.isFinite,

            longitude.isFinite,

            (-90...90).contains(latitude),

            (-180...180).contains(longitude) else {

                throw ParserError.invalidRow(index + 2)
            }

            // Date UTC

            let dateString = row[dateIndex]

            let acquisitionDate: Date

            if let cached = dateCache[dateString] {

                acquisitionDate = cached

            } else {

                guard let date = FIRMSDate.parse(
                    dateString
                ) else {

                    throw ParserError.invalidRow(index + 2)
                }

                dateCache[dateString] = date

                acquisitionDate = date
            }

            // Heure UTC

            guard let time = formatTime(
                row[timeIndex]
            ) else {

                throw ParserError.invalidRow(index + 2)
            }

            // Puissance radiative

            let frp: Double?

            let rawFRP = row[frpIndex]

            if rawFRP.isEmpty || Double(rawFRP) == -999 {

                frp = nil

            } else {

                guard let value = Double(rawFRP),

                      value.isFinite,

                      value >= 0 else {

                    throw ParserError.invalidRow(index + 2)
                }

                frp = value
            }

            // Construction du modèle

            detections.append(

                FireDetection(

                    latitude: latitude,

                    longitude: longitude,

                    acquisitionDate: acquisitionDate,

                    acquisitionTime: time,

                    satellite: row[satelliteIndex],

                    confidence: row[confidenceIndex],

                    frp: frp,

                    dayNight: row[dayNightIndex],

                    source: source
                )
            )
        }

        return detections
    }

    // MARK: - Format de l'heure

    private static func formatTime(
        _ value: String
    ) -> String? {

        guard (1...4).contains(value.count),

              value.allSatisfy({
                  $0.isASCII && $0.isNumber
              }),

              let number = Int(value) else {

            return nil
        }

        let hours = number / 100

        let minutes = number % 100

        guard (0...23).contains(hours),

              (0...59).contains(minutes) else {

            return nil
        }

        return String(
            format: "%02d:%02d",
            hours,
            minutes
        )
    }
}
