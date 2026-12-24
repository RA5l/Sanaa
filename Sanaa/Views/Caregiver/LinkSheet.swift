//
//  LinkSheet.swift
//  Sanaa
//
//  Created by Nada on 12/22/26.
//

import SwiftUI
import CloudKit
import UIKit

// Private, so they can't clash with Theme.swift.
private let navy = Color(.displayP3, red: 32/255, green: 46/255, blue: 106/255)
private let yellow = Color(.displayP3, red: 245/255, green: 195/255, blue: 68/255)
private let gold = Color(red: 166/255, green: 138/255, blue: 93/255)

struct LinkSheet: View {
    var learnerName = "راشد"

    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = LinkViewModel()

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Button { dismiss() } label: {
                    Image(systemName: "chevron.backward")
                        .font(.title3.bold())
                        .frame(width: 44, height: 44)
                        .background(.white, in: Circle())
                        .shadow(color: .black.opacity(0.1), radius: 8)
                }
                .accessibilityLabel("رجوع")
                .frame(maxWidth: .infinity, alignment: .leading)

                HStack(spacing: 40) {
                    phone("أنت")
                    Image(systemName: "link")
                        .font(.system(size: 64))
                        .foregroundStyle(gold)
                        .accessibilityHidden(true)
                    phone("المتعلم")
                }

                Text("اربط حساب \(learnerName) لتتمكن من إرسال المهام و المكافآت إليه.")
                    .font(.appCallout)
                    .multilineTextAlignment(.center)

                Text("قبل ماترسل : جوال المتعلم لازم يكون مسجل بحساب iCloud")
                    .font(.readex(15))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(Color(.systemGray6), in: RoundedRectangle(cornerRadius: 16))

                Text("الربط مرة وحدة بس")
                    .font(.readex(20, .bold))
                    .frame(maxWidth: .infinity, alignment: .leading)

                VStack(spacing: 16) {
                    step("1", "أرسل الرابط لجوال المتعلم")
                    step("2", "اضغط الرابط من جواله و اقبل الدعوة")
                    step("3", "تظهر مهماته و مكافآته تلقائيًا")
                }
            }
            .foregroundStyle(navy)
            .padding(.horizontal, 24)
            .padding(.top, 16)
        }
        .safeAreaInset(edge: .bottom) { buttons }
        .background(Color.white)
        .environment(\.layoutDirection, .rightToLeft)
        .task { await viewModel.checkStatus() }
        .sheet(item: $viewModel.shareItem, onDismiss: {
            Task { await viewModel.checkStatus() }
        }) { item in
            CloudSharingView(share: item.share, container: viewModel.container)
        }
        .alert("تنبيه", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("حسنًا") {}
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private var buttons: some View {
        VStack(spacing: 12) {
            Button {
                Task { await viewModel.sendInvitation() }
            } label: {
                Text(viewModel.isLinked ? "تم الربط ✓" : "إرسال الدعوة")
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(navy, in: Capsule())
            }
            .disabled(viewModel.isLoading || viewModel.isLinked)

            Button { dismiss() } label: {
                Text("الربط لاحقًا")
                    .foregroundStyle(navy)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .overlay(Capsule().stroke(.gray.opacity(0.5)))
                    .contentShape(Capsule())
            }
        }
        .font(.appBody)
        .padding(.horizontal, 32)
        .padding(.vertical, 12)
        .background(Color.white)
    }

    private func phone(_ title: String) -> some View {
        VStack(spacing: 8) {
            Image(systemName: "checkmark")
                .font(.body.bold())
                .frame(width: 32, height: 32)
                .background(yellow, in: Circle())
            Text(title).font(.appBody)
        }
        .frame(width: 72, height: 128)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(.black, lineWidth: 2))
    }

    private func step(_ number: String, _ text: String) -> some View {
        HStack(spacing: 8) {
            Text(number)
                .font(.readex(15))
                .frame(width: 32, height: 32)
                .background(yellow, in: Circle())
            Text(text)
                .font(.readex(15))
                .padding(.horizontal, 16)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .overlay(Capsule().stroke(.gray.opacity(0.5)))
        }
    }
}

/// Apple's own invitation screen, wrapped for SwiftUI.
private struct CloudSharingView: UIViewControllerRepresentable {
    let share: CKShare
    let container: CKContainer

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIViewController(context: Context) -> UICloudSharingController {
        let controller = UICloudSharingController(share: share, container: container)
        controller.availablePermissions = [.allowPrivate, .allowReadWrite]
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: UICloudSharingController, context: Context) {}

    final class Coordinator: NSObject, UICloudSharingControllerDelegate {
        func itemTitle(for csc: UICloudSharingController) -> String? { "سنع" }

        func cloudSharingController(_ csc: UICloudSharingController,
                                    failedToSaveShareWithError error: Error) {
            print("Sharing failed: \(error)")
        }
    }
}

#Preview {
    LinkSheet()
}
