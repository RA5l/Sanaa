//
//  RoutineRules.swift
//  Sanaa
//
//  Created by Shatha on 12/22/26.
//

import Foundation

extension RepeatRule {
    func applies(to date: Date, calendar: Calendar = .current) -> Bool {
        switch self {
        case .daily:
            true
        case .specificDays(let days):
            days.contains(calendar.component(.weekday, from: date))
        case .todayOnly(let dayKey):
            dayKey == RoutineRules.dayKey(for: date, calendar: calendar)
        }
    }
}

enum RoutineRules {
    static func dayKey(for date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    static func todayItems(from items: [RoutineItem], on date: Date) -> [RoutineItem] {
        items
            .filter { !$0.isRemoved && $0.repeatRule.applies(to: date) }
            .sorted { $0.order < $1.order }
    }

    static func progress(of items: [RoutineItem], completions: [Completion]) -> (done: Int, total: Int) {
        let tasks = items.filter { $0.kind == .task }
        let done = tasks.filter { task in completions.contains { $0.itemID == task.id } }.count
        return (done, tasks.count)
    }

    static func canAddBox(to items: [RoutineItem]) -> Bool {
        items.last?.kind != .box
    }

    static func canMove(to index: Int, in items: [RoutineItem], completions: [Completion]) -> Bool {
        let doneCount = items.prefix { item in completions.contains { $0.itemID == item.id } }.count
        return index >= doneCount
    }
}
