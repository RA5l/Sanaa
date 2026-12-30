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
    var onFinished: () -> Void = {}
    @State private var model = CategoriesViewModel()
    @State private var adding = false
    @State private var configuring = false

    var body: some View {
        @Bindable var model = model
        CategoryGrid(model: model, store: store) { adding = true }
            .navigationTitle(Text("categories.title"))
            .onAppear { model.load(from: store) }
            .navigationDestination(item: $model.category) { category in
                TaskChoices(model: model) {
                    model.startConfiguring()
                    configuring = true
                }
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
                    model.addCustom(name, photo: photo, video: video, in: store)
                }
                .multilineTextAlignment(.leading)
                .environment(\.layoutDirection, .rightToLeft)
                .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $configuring, onDismiss: { model.queue = [] }) {
                if let title = model.queue.first, let category = model.category {
                    AddTaskSheet(title: title, category: category, image: model.image(for: title),
                                 video: model.video(for: title),
                                 step: model.step) { repeatRule in
                        model.saveCurrent(in: store, repeatRule: repeatRule)
                        if model.queue.isEmpty {
                            configuring = false
                            model.category = nil
                            onFinished()
                        }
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
                    Text(verbatim: title)
                        .font(.appHeadline)
                        .foregroundStyle(Color(.ink))
                }
            }
            .tint(Color(.ink))
    }
}

private struct CategoryGrid: View {
    let model: CategoriesViewModel
    let store: DataStore
    let add: () -> Void
    private let covers = [
        "مهام منزلية": "تجهيز سفرة الطعام", "الصحة والرياضة": "التنفس العميق",
        "العناية الشخصية": "تسريح الشعر", "المهارات الاجتماعية": "إلقاء السلام والرد عليه",
        "الدينية": "قراءة القرآن أو الاستماع إلى القرآن", "الضيافة": "تقديم التمر",
        "المدرسة": "الذهاب إلى المدرسة"
    ]
    private let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        ScrollView {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(model.categories, id: \.self) { name in
                    Button { model.category = name } label: { card(name) }
                        .accessibilityLabel(Text(verbatim: name))
                        .contextMenu {
                            if model.isCustom(name) {
                                Button("categories.delete", systemImage: "trash", role: .destructive) {
                                    withAnimation(.smooth) { model.removeCategory(name, in: store) }
                                }
                            }
                        }
                }
                Button(action: add) { addCard }
                    .accessibilityLabel(Text("categories.newCategory"))
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
        }
        .background(Color(.systemGroupedBackground))
    }

    private func card(_ name: String) -> some View {
        VStack(spacing: 10) {
            cover(name)
                .frame(maxWidth: .infinity)
                .frame(height: 110)
            Text(verbatim: name)
                .font(.appHeadline)
                .foregroundStyle(.ink)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
        .padding(10)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Color.brandPrimary, in: .rect(cornerRadius: 20))
        .contentShape(.contextMenuPreview, .rect(cornerRadius: 20))
    }

    @ViewBuilder
    private func cover(_ name: String) -> some View {
        if let data = model.covers[name], let image = UIImage(data: data) {
            Image(uiImage: image).resizable().scaledToFit().padding(8)
        } else if let title = covers[name], let asset = TaskLibrary.images[title] {
            Image(asset).resizable().scaledToFit().padding(8)
        } else {
            Image(systemName: "square.grid.2x2")
                .font(.largeTitle)
                .foregroundStyle(Color.ink)
        }
    }

    private var addCard: some View {
        VStack(spacing: 10) {
            Image(systemName: "plus")
                .font(.title2.weight(.semibold))
                .foregroundStyle(.white)
                .frame(width: 52, height: 52)
                .background(Color.ink, in: Circle())
            Text("categories.newCategory")
                .font(.appHeadline)
                .foregroundStyle(.ink)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .frame(minHeight: 160)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.ink.opacity(0.25), style: StrokeStyle(lineWidth: 1.5, dash: [8, 6]))
        }
    }
}

private struct TaskChoices: View {
    let model: CategoriesViewModel
    let next: () -> Void

    var body: some View {
        List {
            Section {
                ForEach(model.titles, id: \.self) { title in
                    let order = model.selection.firstIndex(of: title).map { $0 + 1 }
                    let checked = order != nil
                    Button {
                        model.toggle(title)
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: order.map { "\($0).circle.fill" } ?? "circle")
                                .font(.title2)
                                .foregroundStyle(checked ? Color.ink : Color.secondaryInk)
                                .contentTransition(.symbolEffect(.replace))
                            Text(verbatim: title)
                                .font(.appBody)
                                .foregroundStyle(.ink)
                            Spacer()
                            if title == "صب القهوة" {
                                Text("categories.needsCompanion")
                                    .font(.appCaption)
                                    .foregroundStyle(Color.gift)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.accent.opacity(0.25), in: Capsule())
                            }
                        }
                    }
                    .accessibilityAddTraits(checked ? .isSelected : [])
                    .accessibilityValue(order.map { Text("categories.order \($0)") } ?? Text(verbatim: ""))
                }
            } footer: {
                Text("categories.orderHint")
                    .font(.appFootnote)
            }
        }
        .sensoryFeedback(.selection, trigger: model.selection)
        .safeAreaInset(edge: .bottom) {
            PrimaryButton("common.next", action: next)
                .disabled(model.selection.isEmpty)
                .padding(.horizontal, 20)
                .padding(.vertical, 8)
                .background(.bar)
        }
    }
}

#if DEBUG
#Preview {
    let _ = Theme.applyAppearance()
    NavigationStack {
        CategoriesView(store: DataStore(inMemory: true))
    }
    .tint(.ink)
    .arabicPreview()
}
#endif
