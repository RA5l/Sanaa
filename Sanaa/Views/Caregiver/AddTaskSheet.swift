//
//  AddTaskSheet.swift
//  Sanaa
//
//  Created by Alanoud on 12/22/26.
//

import SwiftUI

struct AddTaskSheet: View {
    private enum Frequency: CaseIterable {
        case daily, specificDays, todayOnly

        var titleKey: LocalizedStringKey {
            switch self {
            case .daily: "addTask.daily"
            case .specificDays: "addTask.specificDays"
            case .todayOnly: "addTask.todayOnly"
            }
        }
    }

    let title: String
    let category: String
    let image: UIImage?
    var video: Data? = nil
    var initialRule: RepeatRule? = nil
    /// Which of the chosen tasks this is, when several were picked together.
    var step: (current: Int, total: Int)? = nil
    let onSave: (RepeatRule) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @State private var frequency = Frequency.daily
    @State private var selectedDays: Set<Int> = []
    @State private var hasArrived = false
    private let weekdays = [7, 1, 2, 3, 4, 5, 6]

    private var repeatRule: RepeatRule? {
        switch frequency {
        case .daily:
            .daily
        case .specificDays:
            selectedDays.isEmpty ? nil : .specificDays(selectedDays)
        case .todayOnly:
            .todayOnly(RoutineRules.dayKey(for: .now))
        }
    }

    private func dayName(_ weekday: Int) -> String {
        var calendar = Calendar.current
        calendar.locale = locale
        return calendar.weekdaySymbols[weekday - 1]
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let step {
                        HStack(spacing: 6) {
                            ForEach(1...step.total, id: \.self) { number in
                                let filled = number < step.current || (number == step.current && hasArrived)
                                Image(systemName: filled ? "\(number).circle.fill" : "\(number).circle")
                                    .font(.title2)
                                    .foregroundStyle(Color(.ink))
                                    .contentTransition(.symbolEffect(.replace))
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(Text("addTask.step \(step.current) \(step.total)"))
                        .task {
                            try? await Task.sleep(for: .milliseconds(250))
                            withAnimation(.smooth) { hasArrived = true }
                        }
                    }
                    ZStack(alignment: .topLeading) {
                        Color(.accent).opacity(0.2)
                        if let video {
                            TaskVideoView(data: video)
                        } else if let image {
                            Image(uiImage: image).resizable().scaledToFit()
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .glassEffect(.regular, in: .rect(cornerRadius: 26))
                                .accessibilityLabel(title)
                        }
                        Text(verbatim: category).font(.appFootnote).foregroundStyle(.brown)
                            .padding(.horizontal, 12).padding(.vertical, 5)
                            .background(.white, in: Capsule()).padding(12)
                    }
                    .frame(height: video == nil ? 182 : 220)
                    .clipShape(.rect(cornerRadius: 26))
                    Text("addTask.howOften").font(.appCallout).opacity(0.75).padding(.top, 12)
                    VStack(spacing: 0) {
                        ForEach(Frequency.allCases, id: \.self) { option in
                            if option != .daily { Divider() }
                            Button { frequency = option } label: {
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text(option.titleKey).font(.appBody)
                                        if option == .todayOnly {
                                            Text("addTask.todayOnly.footer").font(.appFootnote).opacity(0.75)
                                        }
                                    }
                                    Spacer()
                                    if frequency == option { Image(systemName: "checkmark") }
                                }
                                .frame(minHeight: 60).contentShape(Rectangle())
                            }
                            .accessibilityAddTraits(frequency == option ? .isSelected : [])
                            if option == .specificDays && frequency == option {
                                LazyVGrid(columns: [GridItem(.adaptive(minimum: 70))]) {
                                    ForEach(weekdays, id: \.self) { day in
                                        let selected = selectedDays.contains(day)
                                        Button {
                                            if selected { selectedDays.remove(day) }
                                            else { selectedDays.insert(day) }
                                        } label: {
                                            Text(verbatim: dayName(day)).font(.readex(14, .medium))
                                                .frame(maxWidth: .infinity, minHeight: 46)
                                                .foregroundStyle(selected ? .white : Color(.ink))
                                                .background(selected ? Color(.ink) : Color(.systemGray6), in: Capsule())
                                        }
                                        .accessibilityAddTraits(selected ? .isSelected : [])
                                    }
                                }.padding(.bottom, 14)
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .overlay { RoundedRectangle(cornerRadius: 22).stroke(.gray.opacity(0.2)) }
                }
                .padding()
            }
            .foregroundStyle(Color(.ink))
            .buttonStyle(.plain)
            .taskNavigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("common.close", systemImage: "xmark") { dismiss() }
                        .labelStyle(.iconOnly)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("common.save", systemImage: "checkmark") {
                        if let repeatRule { onSave(repeatRule) }
                    }
                    .labelStyle(.iconOnly)
                    .disabled(repeatRule == nil || image == nil)
                }
            }
        }
        .tint(Color(.ink))
        .environment(\.layoutDirection, .rightToLeft)
        .onAppear {
            switch initialRule {
            case .specificDays(let days)?:
                frequency = .specificDays
                selectedDays = days
            case .todayOnly?:
                frequency = .todayOnly
            default:
                break
            }
        }
    }
}

#if DEBUG
#Preview {
    let category = TaskLibrary.categories[5]
    AddTaskSheet(title: TaskLibrary.titles[category]?[2] ?? "", category: category,
                 image: UIImage(named: "taskHospitality3")) { _ in }
        .arabicPreview()
}
#endif
