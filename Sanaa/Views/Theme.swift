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
