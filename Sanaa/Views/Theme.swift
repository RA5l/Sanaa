import SwiftUI
import UIKit

enum ReadexWeight: String {
    case regular = "ReadexPro-Regular"
    case medium = "ReadexPro-Medium"
    case semibold = "ReadexPro-SemiBold"
    case bold = "ReadexPro-Bold"
}

extension Font {
    static func readex(_ size: CGFloat, _ weight: ReadexWeight = .regular, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom(weight.rawValue, size: size, relativeTo: style)
    }

    static let appLargeTitle = readex(34, .bold, relativeTo: .largeTitle)
    static let appTitle = readex(22, .semibold, relativeTo: .title2)
    static let appHeadline = readex(17, .semibold, relativeTo: .headline)
    static let appBody = readex(17, .regular, relativeTo: .body)
    static let appCallout = readex(15, .regular, relativeTo: .callout)
    static let appFootnote = readex(13, .regular, relativeTo: .footnote)
    static let appCaption = readex(11, .medium, relativeTo: .caption)
    static let appButton = readex(17, .semibold, relativeTo: .headline)
    static let appLargeButton = readex(22, .bold, relativeTo: .title2)
    static let appCardTitle = readex(36, .bold, relativeTo: .largeTitle)
}

extension Color {
    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }

    static let gift = Color(hex: 0x8F6420)
    static let cardBorder = Color(hex: 0xE5E5EA)
    static let fieldFill = Color(hex: 0xF2F2F7)
    static var secondaryInk: Color { Color.ink.opacity(0.6) }

    static func category(_ name: String?) -> Color {
        let palette: [UInt32] = [0x3B82F6, 0x16B364, 0x14B8C4, 0x8B5CF6, 0x8F6420, 0xFFC107]
        guard let name, let index = TaskLibrary.categories.firstIndex(of: name), index < palette.count else {
            return Color(hex: 0xFF5A36)
        }
        return Color(hex: palette[index])
    }
}

enum Theme {
    @MainActor
    static func applyAppearance() {
        let ink = UIColor(named: "Ink") ?? .label
        let largeTitle = UIFont(name: ReadexWeight.bold.rawValue, size: 34) ?? .boldSystemFont(ofSize: 34)
        let title = UIFont(name: ReadexWeight.semibold.rawValue, size: 17) ?? .boldSystemFont(ofSize: 17)
        UINavigationBar.appearance().largeTitleTextAttributes = [.font: largeTitle, .foregroundColor: ink]
        UINavigationBar.appearance().titleTextAttributes = [.font: title, .foregroundColor: ink]
    }
}

extension View {
    func arabicPreview() -> some View {
        environment(\.locale, Locale(identifier: "ar"))
            .environment(\.layoutDirection, .rightToLeft)
    }
}
extension Color {
    static let sanaNavy = Color(.displayP3, red: 32/255, green: 46/255, blue: 106/255)
    static let sanaYellow = Color(.displayP3, red: 245/255, green: 195/255, blue: 68/255)
    static let sanaCream = Color(.displayP3, red: 251/255, green: 241/255, blue: 208/255)
    static let sanaBeige = Color(.displayP3, red: 236/255, green: 229/255, blue: 216/255)
}
