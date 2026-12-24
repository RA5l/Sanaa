//
//  CategoriesView.swift
//  Sanaa
//
//  Created by Alanoud on 12/22/26.
//

import SwiftUI

struct CategoriesView: View {
    var store: DataStore = .shared
    var learnerName = ""
    @State private var model = CategoriesViewModel()
    @State private var adding = false
    @State private var configuring = false
    @Environment(\.locale) private var locale

    var body: some View {
        @Bindable var model = model
        CategoryGrid(model: model) { adding = true }
            .padding(.horizontal, 30)
            .taskNavigationTitle(String(localized: "categories.title", bundle: locale.bundle))
            .navigationDestination(item: $model.category) { category in
                TaskChoices(model: model) {
                    model.queue = model.selection
                    configuring = true
                }
                .padding(.horizontal, 30)
                .taskNavigationTitle(category)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("categories.newTask", systemImage: "plus") { adding = true }
                    }
                }
                .foregroundStyle(Color(.ink))
            }
            .onChange(of: model.category) { _, category in
                if category == nil { model.selection.removeAll() }
            }
            .foregroundStyle(Color(.ink))
            .tint(Color(.ink))
            .sheet(isPresented: $adding) {
                CustomTaskSheet(isCategory: model.category == nil, learnerName: learnerName) { name, photo, video in
                    model.addCustom(name, photo: photo, video: video)
                }
                .multilineTextAlignment(.leading)
                .environment(\.layoutDirection, .rightToLeft)
                .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $configuring, onDismiss: { model.queue = [] }) {
                if let title = model.queue.first, let category = model.category {
                    AddTaskSheet(title: title, category: category, image: model.image(for: title),
                                 video: model.video(for: title)) { repeatRule in
                        model.saveCurrent(in: store, repeatRule: repeatRule)
                        if model.queue.isEmpty { configuring = false }
                    }
                    .id(title)
                    .presentationDragIndicator(.visible)
                }
            }
            .alert(Text(LocalizedStringKey(model.error ?? "")), isPresented: Binding(
                get: { model.error != nil }, set: { if !$0 { model.error = nil } }
            )) { Button("common.ok") { model.error = nil } }
            .environment(\.layoutDirection, .rightToLeft)
    }
}

extension View {
    func taskNavigationTitle(_ title: String) -> some View {
        self
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(Color(.ink))
                }
            }
            .tint(Color(.ink))
    }
}

private struct CategoryGrid: View {
    let model: CategoriesViewModel
    let add: () -> Void
    private let covers = [
        "مهام منزلية": "تجهيز سفرة الطعام", "الصحة والرياضة": "التنفس العميق",
        "العناية الشخصية": "تسريح الشعر", "المهارات الاجتماعية": "إلقاء السلام والرد عليه",
        "الدينية": "قراءة القرآن أو الاستماع إلى القرآن", "الضيافة": "تقديم التمر"
    ]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ForEach(model.categories, id: \.self) { name in
                    Button { model.category = name } label: {
                        VStack(spacing: 2) {
                            if let data = model.covers[name], let cover = UIImage(data: data) {
                                Image(uiImage: cover).resizable().scaledToFit()
                            } else if let title = covers[name], let asset = TaskLibrary.images[title] {
                                Image(asset).resizable().scaledToFit()
                            }
                            Text(name).font(.readex(14, .bold)).multilineTextAlignment(.center)
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 150)
                        .background(Color(.brandPrimary), in: .rect(cornerRadius: 32))
                        .overlay { RoundedRectangle(cornerRadius: 32).stroke(Color(.border)) }
                    }
                    .accessibilityLabel(name)
                }
                Color.clear.gridCellUnsizedAxes(.vertical)
                Button(action: add) {
                    Image(systemName: "plus").font(.system(size: 48, weight: .light))
                        .frame(maxWidth: .infinity).frame(height: 150)
                        .background(Color(.systemGray6), in: .rect(cornerRadius: 32))
                        .overlay {
                            RoundedRectangle(cornerRadius: 32)
                                .stroke(Color(.border), style: StrokeStyle(dash: [10, 8]))
                        }
                }
                .accessibilityLabel(Text("categories.newCategory"))
            }
            .buttonStyle(.plain)
            .padding(2)
            .frame(maxWidth: 324)
            .frame(maxWidth: .infinity)
        }
    }
}
private struct TaskChoices: View {

    let model: CategoriesViewModel
    let next: () -> Void

    var body: some View {

        ScrollView {

            VStack(spacing: 8) {

                ForEach(model.titles, id: \.self) { title in

                    let checked = model.selection.contains(title)

                    Button {

                        model.toggle(title)

                    } label: {

                        HStack(spacing: 12) {

                            Image(
                                systemName: checked
                                    ? "checkmark.square.fill"
                                    : "square"
                            )
                            .font(.title2)

                            Text(title)
                                .font(.readex(20, .medium))

                            Spacer()

                            if title == "صب القهوة" {

                                Text("categories.needsCompanion")
                                    .font(.appFootnote)
                                    .foregroundStyle(.brown)
                            }
                        }
                        .padding(.horizontal, 12)
                        .frame(maxWidth: .infinity)
                        .frame(minHeight: 48)
                        .contentShape(Rectangle())
                        .overlay {

                            RoundedRectangle(cornerRadius: 10)
                                .stroke(.gray.opacity(0.25))
                        }
                    }
                    .accessibilityAddTraits(
                        checked ? .isSelected : []
                    )
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity)
            .overlay {

                RoundedRectangle(cornerRadius: 26)
                    .stroke(.gray.opacity(0.2))
            }
            .padding(1)
        }

        // MARK: - Next Button

        Button(action: next) {

            Text("common.next")
                .font(.appHeadline)
                .foregroundStyle(.white)
                .frame(width: 190, height: 46)
                .background(
                    Color(.ink),
                    in: .rect(cornerRadius: 14)
                )
        }
        .disabled(model.selection.isEmpty)
        .opacity(model.selection.isEmpty ? 0.45 : 1)
        .frame(maxWidth: .infinity)
        .padding(.bottom)
    }
}

#Preview {
    @Previewable @State var path = ["categories"]
    @Previewable @State var store = DataStore(inMemory: true)

    // Simulate the parent route so iOS supplies its native back button.
    NavigationStack(path: $path) {
        NavigationLink("categories.title", value: "categories")
            .navigationTitle("tab.routine")
            .navigationDestination(for: String.self) { _ in
                CategoriesView(store: store)
            }
    }
    .tint(Color(.ink))
    .environment(\.layoutDirection, .rightToLeft)
}
