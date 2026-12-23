import SwiftUI

private let navy = Color(.displayP3, red: 32/255, green: 46/255, blue: 106/255)
private let yellow = Color(.displayP3, red: 245/255, green: 195/255, blue: 68/255)

/// The app name appears, fades into the logo, then the app starts.
struct AnimatedSplashView: View {
    let onFinished: () -> Void

    @State private var showName = false
    @State private var showLogo = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            navy.ignoresSafeArea()

            ZStack {
                // Step 1: the name
                Text("سنع")
                    .font(.readex(72, .bold))
                    .foregroundStyle(yellow)
                    .opacity(showName && !showLogo ? 1 : 0)
                    .scaleEffect(reduceMotion ? 1 : (showLogo ? 1.3 : (showName ? 1 : 0.8)))

                // Step 2: the logo
                ZStack(alignment: .bottom) {
                    yellow
                    Image("AppPerson").resizable().scaledToFit()
                }
                .frame(width: 202, height: 195)
                .clipShape(RoundedRectangle(cornerRadius: 44))
                .opacity(showLogo ? 1 : 0)
                .scaleEffect(reduceMotion || showLogo ? 1 : 0.7)
            }
            .offset(y: -64)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("سنع")
        .task { await play() }
    }

    private func play() async {
        withAnimation(.easeOut(duration: 0.7)) { showName = true }
        try? await Task.sleep(for: .seconds(1.3))
        withAnimation(.easeInOut(duration: 0.8)) { showLogo = true }
        try? await Task.sleep(for: .seconds(1.5))
        onFinished()
    }
}

#Preview {
    AnimatedSplashView {}
}