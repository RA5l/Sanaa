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

/// Splash, then "مين انت؟", then the right home page.
struct OnboardingView: View {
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
                    TempLearnerView()          // team: put the real learner page here
                } else {
                    WaitingInviteView { role = "" }.transition(.opacity)
                }
            } else if role == "caregiver" {
                if learnerName.isEmpty {
                    nameEntry.transition(.opacity)
                } else {
                    TempCaregiverView(learnerName: learnerName) { role = "" }   // team: routine page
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
        .modelContainer(DataStore.shared.container)
        .environment(\.layoutDirection, .rightToLeft)
        .environment(\.locale, Locale(identifier: "ar_SA"))
        .preferredColorScheme(.light)
        .task {
            await CloudSyncService.shared.sync()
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
                Text("مين انت ؟").font(.appLargeTitle)
                card("صاحب الرحلة", "RoleLearner", value: "learner")
                card("مقدم الرعاية", "RoleCaregiver", value: "caregiver")
            }
            .foregroundStyle(navy)
            .padding(.top, 64)
            .frame(maxWidth: .infinity)
        }
        .background(Color.white)
    }

    private func card(_ title: String, _ image: String, value: String) -> some View {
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
            Text("وش اسم صاحب الرحلة؟").font(.appButton)
            TextField("الاسم", text: $nameDraft)
                .textFieldStyle(.roundedBorder)
            Button("التالي") {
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
            .accessibilityLabel("رجوع")
            .padding(16)
        }
    }
}

// MARK: - Temporary pages, only to test your part

private struct TempCaregiverView: View {
    let learnerName: String
    let onBack: () -> Void      // goes back to "مين انت؟"
    @Query(sort: \RoutineItem.order) private var items: [RoutineItem]
    @Query private var completions: [Completion]
    @State private var showTask = false
    @State private var showLink = false

    var body: some View {
        List {
            Button("مهمة جديدة") { showTask = true }
            Button("ربط جوال \(learnerName)") { showLink = true }
            ForEach(items.filter { !$0.isRemoved }) { item in
                let done = completions.contains {
                    $0.id == Completion.makeID(itemID: item.id, date: Date())
                }
                Text(done ? "✓ \(item.title)" : item.title)
            }
        }
        .refreshable { await CloudSyncService.shared.sync() }
        .safeAreaInset(edge: .top) {
            Button(action: onBack) {
                Image(systemName: "chevron.backward")
                    .font(.title3.bold())
                    .foregroundStyle(navy)
                    .frame(width: 44, height: 44)
                    .background(Color(.systemGray6), in: Circle())
            }
            .accessibilityLabel("رجوع")
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
        }
        .sheet(isPresented: $showTask) {
            CustomTaskSheet(learnerName: learnerName) { title, photo, video in
                DataStore.shared.addTask(title: title, photo: photo, video: video)
            }
        }
        .sheet(isPresented: $showLink) { LinkSheet(learnerName: learnerName) }
    }
}

private struct TempLearnerView: View {
    @Query(sort: \RoutineItem.order) private var items: [RoutineItem]
    @Query private var completions: [Completion]

    private var remaining: [RoutineItem] {
        items.filter { item in
            !item.isRemoved && !completions.contains {
                $0.id == Completion.makeID(itemID: item.id, date: Date())
            }
        }
    }

    var body: some View {
        List {
            if items.isEmpty { Text("ما فيه مهام اليوم") }
            ForEach(remaining) { item in
                VStack {
                    if let video = item.video {
                        TaskVideoView(data: video)
                    }
                    HStack {
                        Text(item.title)
                        Spacer()
                        Button("خلصت ✓") { DataStore.shared.markDone(item) }
                            .buttonStyle(.borderless)   // only the button reacts
                    }
                }
            }
        }
        .refreshable { await CloudSyncService.shared.sync() }
    }
}

#Preview {
    OnboardingView()
}
