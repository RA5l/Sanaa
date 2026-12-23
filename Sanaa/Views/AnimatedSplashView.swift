//
//  AnimatedSplashView.swift
//  Sanaa
//
//  Created by Nada on 13/07/1448 AH.
//


import SwiftUI

struct AnimatedSplashView: View {
    let onFinished: () -> Void
    @State private var appeared = false

    var body: some View {
        ZStack {
            Color(.displayP3, red: 32/255, green: 46/255, blue: 106/255)

            Text("\nسنع\n ")        // the empty lines give the ع room
                .font(.readex(64, .bold))
                .foregroundStyle(Color(.displayP3, red: 245/255, green: 195/255, blue: 68/255))
                .multilineTextAlignment(.center)
                .opacity(appeared ? 1 : 0)
                .scaleEffect(appeared ? 1 : 0.94)
        }
        .ignoresSafeArea()
        .task {
            withAnimation(.easeOut(duration: 0.8)) { appeared = true }
            try? await Task.sleep(for: .seconds(1.6))
            onFinished()
        }
    }
}

#Preview {
    AnimatedSplashView {}
}
