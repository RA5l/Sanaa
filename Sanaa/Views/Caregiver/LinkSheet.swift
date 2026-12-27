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
    var learnerName = ""

    @Environment(\.dismiss) private var dismiss
    @State private var viewModel = LinkViewModel()

    var body: some View {
        NavigationStack {
            content
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("common.close", systemImage: "xmark", role: .cancel) { dismiss() }
                    }
                }
        }
        .tint(navy)
        .environment(\.layoutDirection, .rightToLeft)
    }

    private var content: some View {
        ScrollView {
            VStack(spacing: 24) {
                HStack(spacing: 40) {
                    phone("link.you")
                    Image(systemName: "link")
                        .font(.system(size: 64))
                        .foregroundStyle(gold)
                        .accessibilityHidden(true)
                    phone("link.learner")
                }

                Text("link.intro \(learnerName)")
                    .font(.appCallout)
                    .multilineTextAlignment(.center)

                Text("link.requirement \(learnerName)")
                    .font(.readex(15))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(12)
                    .background(Color(.systemGray6), in: RoundedRectangle(cornerRadius: 16))

                Text("link.once")
                    .font(.readex(20, .bold))
                    .frame(maxWidth: .infinity, alignment: .leading)

                VStack(spacing: 16) {
                    step(1, "link.step1")
                    step(2, "link.step2 \(learnerName)")
                    step(3, "link.step3 \(learnerName)")
                    step(4, "link.step4")
                }

                Text("link.copyWarning")
                    .font(.readex(13))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .foregroundStyle(navy)
            .padding(.horizontal, 24)
            .padding(.top, 16)
        }
        .safeAreaInset(edge: .bottom) { buttons }
        .background(Color.white)
        .task { await viewModel.checkStatus() }
        .sheet(item: $viewModel.shareItem, onDismiss: {
            Task { await viewModel.checkStatus() }
        }) { item in
            CloudSharingView(share: item.share, container: viewModel.container)
        }
        .alert("link.alert.title", isPresented: Binding(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("common.ok") {}
        } message: {
            Text(LocalizedStringKey(viewModel.errorMessage ?? ""))
        }
    }

    private var buttons: some View {
        VStack(spacing: 12) {
            if viewModel.isLinked {
                Label {
                    Text("link.linked.status \(learnerName)")
                } icon: {
                    Image(systemName: "checkmark.circle.fill")
                        .symbolEffect(.bounce, value: viewModel.isLinked)
                }
                .font(.appHeadline)
                .foregroundStyle(Color.success)
                .frame(maxWidth: .infinity, minHeight: 52)
                .background(Color.success.opacity(0.12), in: Capsule())
                .accessibilityElement(children: .combine)
            } else {
                Button {
                    Task { await viewModel.sendInvitation() }
                } label: {
                    Text("link.send")
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(navy, in: Capsule())
                }
                .disabled(viewModel.isLoading)
            }

            if viewModel.hasShare {
                Button {
                    viewModel.isUnlinkConfirmationPresented = true
                } label: {
                    Text("link.unlink")
                        .foregroundStyle(Color.error)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .overlay(Capsule().stroke(Color.error.opacity(0.5)))
                        .contentShape(Capsule())
                }
                .disabled(viewModel.isLoading)
                .confirmationDialog("link.unlink.title", isPresented: $viewModel.isUnlinkConfirmationPresented, titleVisibility: .visible) {
                    Button("link.unlink.confirm", role: .destructive) {
                        Task { await viewModel.unlink() }
                    }
                    Button("common.cancel", role: .cancel) {}
                } message: {
                    Text("link.unlink.message \(learnerName)")
                }
            }

            if !viewModel.isLinked {
                Button { dismiss() } label: {
                    Text("link.later")
                        .foregroundStyle(navy)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .overlay(Capsule().stroke(.gray.opacity(0.5)))
                        .contentShape(Capsule())
                }
            }
        }
        .font(.appBody)
        .buttonStyle(.plain)
        .padding(.horizontal, 32)
        .padding(.vertical, 12)
        .background(Color.white)
        .animation(.smooth, value: viewModel.isLinked)
        .animation(.smooth, value: viewModel.hasShare)
    }

    private func phone(_ title: LocalizedStringKey) -> some View {
        VStack(spacing: 8) {
            Image(systemName: "checkmark")
                .font(.body.bold())
                .frame(width: 32, height: 32)
                .background(yellow, in: Circle())
            Text(title)
                .font(.readex(13))
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.8)
        }
        .padding(.horizontal, 4)
        .frame(width: 80, height: 128)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(.black, lineWidth: 2))
    }

    private func step(_ number: Int, _ text: LocalizedStringKey) -> some View {
        HStack(spacing: 8) {
            Text(number, format: .number)
                .font(.readex(15))
                .frame(width: 32, height: 32)
                .background(yellow, in: Circle())
            Text(text)
                .font(.readex(15))
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .overlay(RoundedRectangle(cornerRadius: 22).stroke(.gray.opacity(0.5)))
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
        func itemTitle(for csc: UICloudSharingController) -> String? { String(localized: "app.name") }

        func cloudSharingController(_ csc: UICloudSharingController,
                                    failedToSaveShareWithError error: Error) {
            print("Sharing failed: \(error)")
        }
    }
}

#Preview {
    LinkSheet()
}
