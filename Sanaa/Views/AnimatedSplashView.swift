//
//  AnimatedSplashView.swift
//  Sanaa
//
//  Created by Nada on 13/07/1448 AH.
//


import SwiftUI
import UIKit

private let navy = Color(.displayP3, red: 32/255, green: 46/255, blue: 106/255)
private let yellow = Color(.displayP3, red: 245/255, green: 195/255, blue: 68/255)

struct AnimatedSplashView: View {
    let onFinished: () -> Void

    @State private var dropY: CGFloat = -600   // starts above the screen
    @State private var showName = false

    private let person = UIImage(named: "AppPerson")?.trimmed()

    var body: some View {
        ZStack {
            navy


            // The square
            ZStack {
                yellow

                // The guy leaves through the top
                if let person {
                    Image(uiImage: person)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 160, height: 177, alignment: .bottom)
                        .frame(width: 202, height: 195, alignment: .bottom)
                        .offset(y: showName ? -195 : 0)
                }

                // The name comes from the bottom
                Text("app.name")
                    .font(.system(size: 64, weight: .bold))
                    .foregroundStyle(navy)
                    .offset(y: showName ? 0 : 195)
            }
            .frame(width: 202, height: 195)
            .clipShape(RoundedRectangle(cornerRadius: 44))
            .offset(y: dropY)
        }
        .ignoresSafeArea()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("app.name"))
        .task { await play() }
    }

    private func play() async {
        // 1. Drop in
        withAnimation(.spring(duration: 0.6, bounce: 0.35)) { dropY = 0 }
        await wait(0.9)

        // 2. Dip down
        withAnimation(.easeInOut(duration: 0.5)) { dropY = 24 }
        await wait(0.5)

        // 3. Hop up and swap the guy with the name
        withAnimation(.easeInOut(duration: 0.3)) {
            dropY = -22
            showName = true
        }
        await wait(0.1)

        // 4. Land softly, then go to the next page
        withAnimation(.spring(duration: 0.6, bounce: 0.3)) { dropY = 0 }
        await wait(1.1)
        onFinished()
    }

    private func wait(_ seconds: Double) async {
        try? await Task.sleep(for: .seconds(seconds))
    }
}

private extension UIImage {
    /// Cuts away the see-through edges, so the guy sits in the right place.
    func trimmed() -> UIImage {
        guard let image = cgImage else { return self }
        let width = image.width, height = image.height
        var alpha = [UInt8](repeating: 0, count: width * height)

        alpha.withUnsafeMutableBytes { buffer in
            let context = CGContext(
                data: buffer.baseAddress, width: width, height: height,
                bitsPerComponent: 8, bytesPerRow: width,
                space: CGColorSpaceCreateDeviceGray(),
                bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue)
            context?.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
        }

        var minX = width, minY = height, maxX = 0, maxY = 0
        for y in 0..<height {
            for x in 0..<width where alpha[y * width + x] > 20 {
                minX = min(minX, x); maxX = max(maxX, x)
                minY = min(minY, y); maxY = max(maxY, y)
            }
        }
        guard minX <= maxX,
              let cut = image.cropping(to: CGRect(x: minX, y: minY,
                                                  width: maxX - minX + 1,
                                                  height: maxY - minY + 1))
        else { return self }
        return UIImage(cgImage: cut)
    }
}

#Preview {
    AnimatedSplashView {}
}
