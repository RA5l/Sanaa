//
//  AddTaskSheet.swift
//  Sanaa
//
//  Created by Alanoud on 12/22/26.
//

import SwiftUI

struct AddTaskSheet: View {
    let title: String
    let category: String
    let image: UIImage?
    var video: Data? = nil
    let onSave: (RepeatRule) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var frequency = "كل يوم"
    @State private var selectedDays: Set<String> = []
    private let days = ["السبت", "الأحد", "الإثنين", "الثلاثاء", "الأربعاء", "الخميس", "الجمعة"]
    private let weekdays = [7, 1, 2, 3, 4, 5, 6]

    private var repeatRule: RepeatRule? {
        switch frequency {
        case "أيام محددة":
            let picked = days.indices.filter { selectedDays.contains(days[$0]) }.map { weekdays[$0] }
            return picked.isEmpty ? nil : .specificDays(Set(picked))
        case "اليوم فقط":
            return .todayOnly(RoutineRules.dayKey(for: .now))
        default:
            return .daily
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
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
                        Text(category).font(.appFootnote).foregroundStyle(.brown)
                            .padding(.horizontal, 12).padding(.vertical, 5)
                            .background(.white, in: Capsule()).padding(12)
                    }
                    .frame(height: video == nil ? 182 : 220)
                    .clipShape(.rect(cornerRadius: 26))
                    Text("كم مرة؟").font(.appCallout).opacity(0.75).padding(.top, 12)
                    VStack(spacing: 0) {
                        ForEach(["كل يوم", "أيام محددة", "اليوم فقط"], id: \.self) { option in
                            if option != "كل يوم" { Divider() }
                            Button { frequency = option } label: {
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text(option).font(.appBody)
                                        if option == "اليوم فقط" {
                                            Text("تنحذف لحالها بعد اليوم").font(.appFootnote).opacity(0.75)
                                        }
                                    }
                                    Spacer()
                                    if frequency == option { Image(systemName: "checkmark") }
                                }
                                .frame(minHeight: 60).contentShape(Rectangle())
                            }
                            .accessibilityAddTraits(frequency == option ? .isSelected : [])
                            if option == "أيام محددة" && frequency == option {
                                LazyVGrid(columns: [GridItem(.adaptive(minimum: 70))]) {
                                    ForEach(days, id: \.self) { day in
                                        let selected = selectedDays.contains(day)
                                        Button {
                                            if selected { selectedDays.remove(day) }
                                            else { selectedDays.insert(day) }
                                        } label: {
                                            Text(day).font(.readex(14, .medium))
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
                    Button("إغلاق", systemImage: "xmark") { dismiss() }
                        .labelStyle(.iconOnly)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("حفظ", systemImage: "checkmark") {
                        if let repeatRule { onSave(repeatRule) }
                    }
                    .labelStyle(.iconOnly)
                    .disabled(repeatRule == nil || image == nil)
                }
            }
        }
        .tint(Color(.ink))
        .environment(\.layoutDirection, .rightToLeft)
    }
}

#Preview {
    AddTaskSheet(title: "تقديم التمر", category: "الضيافة", image: UIImage(named: "taskHospitality3")) { _ in }
}
