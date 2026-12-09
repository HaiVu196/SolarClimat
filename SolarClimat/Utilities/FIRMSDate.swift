//
//  FIRMSDate.swift
//  SolarClimat
//
//  Created by tplocal on 09/12/2026.
//


import Foundation

enum FIRMSDate {

    static var calendar: Calendar {

        var calendar = Calendar(
            identifier: .gregorian
        )

        calendar.timeZone =
            TimeZone(secondsFromGMT: 0) ?? .gmt

        return calendar
    }

    private static func makeFormatter() -> DateFormatter {

        let formatter = DateFormatter()

        formatter.locale = Locale(
            identifier: "en_US_POSIX"
        )

        formatter.calendar = calendar

        formatter.timeZone = calendar.timeZone

        formatter.dateFormat = "yyyy-MM-dd"

        formatter.isLenient = false

        return formatter
    }

    // MARK: - String vers Date

    static func parse(_ value: String) -> Date? {

        let formatter = makeFormatter()

        guard let date = formatter.date(from: value),

              formatter.string(from: date) == value else {

            return nil
        }

        return date
    }

    // MARK: - Date vers String

    static func format(_ date: Date) -> String {

        makeFormatter().string(from: date)
    }

    // MARK: - Début de journée UTC

    static func startOfDay(_ date: Date) -> Date {

        calendar.startOfDay(for: date)
    }
}
