//
//  RoutineRules.swift
//  Sanaa
//
//  Created by Shatha on 12/22/26.
//

import Foundation

enum Repeat: Codable, Hashable {

    case daily
    case specificDays(Set<Int>)
    case todayOnly(String)

    // MARK: - Check Repetition

    func applies(to date: Date, calendar: Calendar = .current) -> Bool {

        switch self {

        case .daily:
            return true

        case .specificDays(let days):
            // Calendar: Sunday = 1, Saturday = 7
            let weekday = calendar.component(.weekday, from: date)
            return days.contains(weekday)

        case .todayOnly(let dayKey):
            return dayKey == Self.dayKey(for: date, calendar: calendar)
        }
    }

    // MARK: - Day Key

    static func dayKey(
        for date: Date,
        calendar: Calendar = .current
    ) -> String {

        let components = calendar.dateComponents(
            [.year, .month, .day],
            from: date
        )

        return String(
            format: "%04d-%02d-%02d",
            components.year ?? 0,
            components.month ?? 0,
            components.day ?? 0
        )
    }
}
