//
//  CustomTaskSheet.swift
//  Sanaa
//
//  Created by Nada on 12/22/26.
//

import SwiftUI
import PhotosUI
import UIKit

private let navy = Color(.displayP3, red: 32/255, green: 46/255, blue: 106/255)
private let yellow = Color(.displayP3, red: 245/255, green: 195/255, blue: 68/255)
private let cream = Color(.displayP3, red: 251/255, green: 241/255, blue: 208/255)

/// "مهمة جديدة", and "قسم جديد" when isCategory is true.
struct CustomTaskSheet: View {
    var isCategory = false
    var learnerName = "راشد"
    let onSave: (String, Data) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var picked: PhotosPickerItem?
    @State private var photo: Data?
    @State private var showPicker = false

    private var trimmed: String { name.trimmingCharacters(in: .whitespaces) }
    private var canSave: Bool { !trimmed.isEmpty && photo != nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                circleButton("xmark", "إغلاق", background: Color(.systemGray6), tint: .black) { dismiss() }
                Spacer()
                Text(isCategory ? "قسم جديد" : "مهمة جديدة").font(.appHeadline)
                Spacer()
                circleButton("checkmark", "حفظ", background: navy, tint: .white) {
                    guard let photo else { return }
                    onSave(trimmed, photo)
                    dismiss()
                }
                .disabled(!canSave)
                .opacity(canSave ? 1 : 0.5)
            }

            Button { showPicker = true } label: { photoBox }
                .buttonStyle(.plain)
                .photosPicker(isPresented: $showPicker, selection: $picked, matching: .images)
                .overlay(alignment: .topLeading) {
                    if !isCategory {
                        Text("مهام خاصة").font(.appFootnote)
                            .padding(.horizontal, 8).padding(.vertical, 4)
                            .background(.white, in: Capsule())
                            .padding(12)
                    }
                }

            Text("الاسم").font(.readex(15))
            TextField("مثلًا: يسقي الزرع", text: $name)
                .font(.appBody)
                .padding(.horizontal, 16)
                .frame(minHeight: 52)
                .overlay(RoundedRectangle(cornerRadius: 24).stroke(.gray.opacity(0.3)))
            Text("الاسم والصورة لازم، عشان \(learnerName) يعرف \(isCategory ? "القسم" : "المهمة")")
                .font(.appFootnote)
                .foregroundStyle(.secondary)
            Spacer()
        }
        .foregroundStyle(navy)
        .padding(16)
        .background(Color.white)
        .environment(\.layoutDirection, .rightToLeft)
        .presentationDragIndicator(.visible)
        .onChange(of: picked) {
            Task {
                if let data = try? await picked?.loadTransferable(type: Data.self) {
                    photo = shrink(data)
                }
            }
        }
    }

    @ViewBuilder private var photoBox: some View {
        ZStack {
            cream
            if let photo, let image = UIImage(data: photo) {
                Image(uiImage: image).resizable().scaledToFit()
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "camera")
                        .foregroundStyle(yellow)
                        .frame(width: 56, height: 56)
                        .background(navy, in: Circle())
                    // Photos only for now. Video comes later.
                    Text("أضف صورة أو فيديو").font(.readex(15)).foregroundStyle(navy)
                }
            }
        }
        .frame(height: 148)
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }

    private func circleButton(_ icon: String, _ label: String, background: Color, tint: Color,
                              action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .foregroundStyle(tint)
                .frame(width: 44, height: 44)
                .background(background, in: Circle())
        }
        .accessibilityLabel(label)
    }

    /// Makes big photos smaller so they upload quickly.
    private func shrink(_ data: Data) -> Data? {
        guard let image = UIImage(data: data) else { return nil }
        let ratio = min(1, 1024 / max(image.size.width, image.size.height))
        let size = CGSize(width: image.size.width * ratio, height: image.size.height * ratio)
        return image.preparingThumbnail(of: size)?.jpegData(compressionQuality: 0.8)
    }
}

#Preview {
    CustomTaskSheet { _, _ in }
}
