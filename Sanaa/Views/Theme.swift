import SwiftUI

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
    static let appTitle = readex(28, .bold, relativeTo: .title)
    static let appHeadline = readex(17, .semibold, relativeTo: .headline)
    static let appBody = readex(17, .regular, relativeTo: .body)
    static let appCallout = readex(16, .regular, relativeTo: .callout)
    static let appFootnote = readex(13, .regular, relativeTo: .footnote)
    static let appCardTitle = readex(36, .bold, relativeTo: .largeTitle)
    static let appButton = readex(22, .bold, relativeTo: .title2)
}
extension Color {
    static let sanaNavy = Color(.displayP3, red: 32/255, green: 46/255, blue: 106/255)
    static let sanaYellow = Color(.displayP3, red: 245/255, green: 195/255, blue: 68/255)
    static let sanaCream = Color(.displayP3, red: 251/255, green: 241/255, blue: 208/255)
    static let sanaBeige = Color(.displayP3, red: 236/255, green: 229/255, blue: 216/255)
}
