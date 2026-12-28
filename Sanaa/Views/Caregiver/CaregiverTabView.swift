//
//  CaregiverTabView.swift
//  Sanaa
//
//  Created by Shatha on 12/24/26.
//

import SwiftUI

enum CaregiverTab: Hashable {
    case routine, tasks, rewards
}

struct CaregiverTabView: View {
    let container: AppContainer
    let learnerName: String
    @State private var tab: CaregiverTab = .routine
    @State private var isLinkPresented = false

    var body: some View {
        TabView(selection: $tab) {
            Tab("tab.routine", systemImage: "calendar", value: CaregiverTab.routine) {
                RoutineView(
                    viewModel: container.routine,
                    onSetup: { tab = .tasks },
                    onLink: { isLinkPresented = true }
                )
            }
            Tab("tab.tasks", systemImage: "square.grid.2x2", value: CaregiverTab.tasks) {
                NavigationStack {
                    CategoriesView(store: container.store, learnerName: learnerName) {
                        tab = .routine
                    }
                }
            }
            Tab("tab.rewards", systemImage: "gift", value: CaregiverTab.rewards) {
                RewardsView(viewModel: container.rewards)
            }
        }
        .tint(.ink)
        .sheet(isPresented: $isLinkPresented) {
            LinkSheet(learnerName: learnerName)
        }
    }
}

#if DEBUG
#Preview {
    let _ = Theme.applyAppearance()
    CaregiverTabView(container: AppContainer(store: DemoData.caregiver()), learnerName: "Rashed")
        .arabicPreview()
}

#endif
