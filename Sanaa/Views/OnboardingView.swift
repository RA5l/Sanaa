//
//  OnboardingView.swift
//  Sanaa
//
//  Created by Nada on 12/22/26.
//

import SwiftUI
import SwiftData
import Combine

private let navy = Color(.displayP3, red: 32/255, green: 46/255, blue: 106/255)
private let yellow = Color(.displayP3, red: 245/255, green: 195/255, blue: 68/255)
private let beige = Color(.displayP3, red: 236/255, green: 229/255, blue: 216/255)

/// Splash, then role selection, then the right home page.
struct OnboardingView: View {
    let container: AppContainer
    @AppStorage("userRole") private var role = ""
    @AppStorage("learnerName") private var learnerName = ""
    @State private var nameDraft = ""
    @AppStorage("didOfferLink") private var didOfferLink = false
    @State private var showFirstLink = false
    @AppStorage("isLinked") private var isLinked = false
    @State private var showSplash = true
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            if showSplash {
                AnimatedSplashView { showSplash = false }
                    .transition(.opacity)
                    .zIndex(1)      // fades out on top of the next page
            } else if role == "learner" {
                if isLinked {
                    TodayView(container: container)
                } else {
                    WaitingInviteView { role = "" }.transition(.opacity)
                }
            } else if role == "caregiver" {
                if learnerName.isEmpty {
                    nameEntry.transition(.opacity)
                } else {
                    CaregiverTabView(container: container, learnerName: learnerName)
                        // Opens by itself one time only, for a new user.
                        .onAppear {
                            if !didOfferLink {
                                didOfferLink = true
                                showFirstLink = true
                            }
                        }
                        .sheet(isPresented: $showFirstLink) {
                            LinkSheet(learnerName: learnerName)
                        }
                        .transition(.opacity)
                }
            } else {
                roleSelection.transition(.opacity)
            }
        }
        // Screens fade into each other instead of jumping.
        .animation(.easeInOut(duration: 0.35), value: showSplash)
        .animation(.easeInOut(duration: 0.35), value: role)
        .animation(.easeInOut(duration: 0.35), value: learnerName)
        .animation(.easeInOut(duration: 0.35), value: isLinked)
        .modelContainer(container.store.container)
        .environment(\.layoutDirection, .rightToLeft)
        .environment(\.locale, Locale(identifier: "ar_SA"))
        .preferredColorScheme(.light)
        .task {
            while !Task.isCancelled {
                await CloudSyncService.shared.sync()
                try? await Task.sleep(for: .seconds(30))
            }
        }
        .onChange(of: scenePhase) {
            if scenePhase == .active { Task { await CloudSyncService.shared.sync() } }
        }
        .onReceive(NotificationCenter.default.publisher(for: .sanaaShareAccepted)) { _ in
            Task { await CloudSyncService.shared.sync() }
        }
    }

    private var roleSelection: some View {
        ScrollView {
            VStack(spacing: 32) {
                Text("onboarding.title").font(.appLargeTitle)
                card("role.youth", "RoleLearner", value: "learner")
                card("role.caregiver", "RoleCaregiver", value: "caregiver")
            }
            .foregroundStyle(navy)
            .padding(.top, 64)
            .frame(maxWidth: .infinity)
        }
        .background(Color.white)
    }

    private func card(_ title: LocalizedStringKey, _ image: String, value: String) -> some View {
        Button { role = value } label: {
            VStack(spacing: 8) {
                Text(title).font(.appButton).padding(.top, 16)
                Spacer(minLength: 0)
                Image(image)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 246, height: 172, alignment: .bottom)
                    .accessibilityHidden(true)
            }
            .frame(width: 278)
            .frame(minHeight: 232)
            .background(beige)
            .clipShape(RoundedRectangle(cornerRadius: 32))
        }
        .buttonStyle(.plain)
    }

    private var nameEntry: some View {
        VStack(spacing: 24) {
            Text("onboarding.namePrompt").font(.appButton)
            TextField("onboarding.namePlaceholder", text: $nameDraft)
                .textFieldStyle(.roundedBorder)
            Button("common.next") {
                learnerName = nameDraft.trimmingCharacters(in: .whitespaces)
            }
            .buttonStyle(.borderedProminent)
            .tint(navy)
            .disabled(nameDraft.trimmingCharacters(in: .whitespaces).isEmpty)
        }
        .padding(32)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .topLeading) {
            Button { role = "" } label: {
                Image(systemName: "chevron.backward")
                    .font(.title3.bold())
                    .foregroundStyle(navy)
                    .frame(width: 44, height: 44)
            }
            .accessibilityLabel(Text("common.back"))
            .padding(16)
        }
    }
}

#Preview {
    OnboardingView(container: AppContainer(store: DataStore(inMemory: true)))
}
