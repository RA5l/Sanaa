//
//  ReminderSheet.swift
//  Sanaa
//
//  Created by Raseel on 12/28/26.
//

import SwiftUI

struct ReminderSheet: View {
    let learnerName: String
    @Environment(\.dismiss) private var dismiss
    @State private var isEnabled = NotificationService.shared.isReminderEnabled
    @State private var time = ReminderSheet.date(from: NotificationService.shared.reminderMinutes)

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Image(systemName: "sun.horizon.fill")
                        .symbolRenderingMode(.multicolor)
                        .font(.system(size: 44))
                        .frame(width: 88, height: 88)
                        .background(Color.accent.opacity(0.2), in: Circle())
                        .accessibilityHidden(true)
                    Text("reminder.message \(learnerName)")
                        .font(.appCallout)
                        .foregroundStyle(Color.secondaryInk)
                        .multilineTextAlignment(.center)
                    VStack(spacing: 0) {
                        Toggle("reminder.enabled", isOn: $isEnabled.animation(.smooth))
                            .font(.appBody)
                            .foregroundStyle(.ink)
                            .padding(16)
                        if isEnabled {
                            Divider()
                                .padding(.horizontal, 16)
                            DatePicker("reminder.time", selection: $time, displayedComponents: .hourAndMinute)
                                .datePickerStyle(.wheel)
                                .labelsHidden()
                                .frame(maxWidth: .infinity)
                                .transition(.opacity)
                        }
                    }
                    .background(.white, in: .rect(cornerRadius: 16))
                    .overlay {
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.cardBorder)
                    }
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("reminder.title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("common.cancel", systemImage: "xmark", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("common.save", systemImage: "checkmark", action: save)
                }
            }
            .tint(.ink)
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    private func save() {
        let parts = Calendar.current.dateComponents([.hour, .minute], from: time)
        NotificationService.shared.updateReminder(enabled: isEnabled, minutes: (parts.hour ?? 7) * 60 + (parts.minute ?? 0))
        dismiss()
    }

    private static func date(from minutes: Int) -> Date {
        Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: .now) ?? .now
    }
}

#if DEBUG
#Preview {
    ReminderSheet(learnerName: "Rashed")
        .arabicPreview()
}
#endif
