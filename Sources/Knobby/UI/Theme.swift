import SwiftUI

/// Visual constants matched to Design/reference.html.
enum Theme {
    // MARK: Shell (Tomato)
    static let tomato = Color(red: 0xF4 / 255, green: 0x57 / 255, blue: 0x2F / 255)
    static let highlight = Color(red: 0xFF / 255, green: 0x86 / 255, blue: 0x61 / 255)
    static let shellShadow = Color(red: 0xB9 / 255, green: 0x35 / 255, blue: 0x13 / 255)
    static let ink = Color(red: 0x7D / 255, green: 0x20 / 255, blue: 0x0A / 255)

    // MARK: Surfaces & Text
    static let cream = Color(red: 0xF6 / 255, green: 0xEE / 255, blue: 0xDF / 255)
    static let screen = Color(red: 0x19 / 255, green: 0x16 / 255, blue: 0x14 / 255)
    static let bezel = Color(red: 0x0D / 255, green: 0x0B / 255, blue: 0x0A / 255)

    static let secondaryText = Color(red: 0xB5 / 255, green: 0xA8 / 255, blue: 0x99 / 255)
    static let mutedText = Color(red: 0x8D / 255, green: 0x81 / 255, blue: 0x77 / 255)

    // MARK: Rows
    static let rowBackground = Color(red: 0x2B / 255, green: 0x26 / 255, blue: 0x23 / 255)
    static let rowHover = Color(red: 0x3A / 255, green: 0x33 / 255, blue: 0x2F / 255)
    static let rowFill = Color(red: 0xA9 / 255, green: 0x9C / 255, blue: 0x8C / 255)
    static let rowText = Color(red: 0xD9 / 255, green: 0xCF / 255, blue: 0xC0 / 255)

    // MARK: Knob & Buttons
    static let knobTop = Color(red: 0xFF / 255, green: 0xFA / 255, blue: 0xF0 / 255)
    static let knobBottom = Color(red: 0xDD / 255, green: 0xD0 / 255, blue: 0xB8 / 255)
    static let hardwareEdge = Color(red: 0xB7 / 255, green: 0xAA / 255, blue: 0x92 / 255)
    static let knobKnurl = Color(red: 0xCB / 255, green: 0xBD / 255, blue: 0xA2 / 255)
    static let tapeGroove = Color(red: 0x3A / 255, green: 0x32 / 255, blue: 0x2D / 255)
    static let tapeSheen = Color(red: 0x6D / 255, green: 0x60 / 255, blue: 0x58 / 255)

    // MARK: Ghost
    static let girlfriend = Color(red: 0xFF / 255, green: 0xD6 / 255, blue: 0xCB / 255)
    static let phone = Color(red: 0xFF / 255, green: 0xC0 / 255, blue: 0x4D / 255)
    static let discoBlue = Color(red: 0x6F / 255, green: 0xC7 / 255, blue: 0xE8 / 255)
    static let videoRed = Color(red: 0xF0 / 255, green: 0x14 / 255, blue: 0x2F / 255)
    static let pageGray = Color(red: 0xE4 / 255, green: 0xE2 / 255, blue: 0xDF / 255)
    static let wood = Color(red: 0xB8 / 255, green: 0x74 / 255, blue: 0x48 / 255)
    static let woodShade = Color(red: 0x84 / 255, green: 0x4C / 255, blue: 0x2C / 255)
    static let cheek = Color(red: 0xFF / 255, green: 0xAB / 255, blue: 0x93 / 255)

    // MARK: Layout
    static let panelWidth: CGFloat = 368
    static let screenHeight: CGFloat = 346

    // MARK: Fonts
    static func rounded(_ size: CGFloat, weight: Font.Weight = .heavy) -> Font {
        .system(size: size, weight: weight, design: .rounded)
    }

    static var shellGradient: LinearGradient {
        LinearGradient(
            stops: [
                .init(color: highlight, location: 0),
                .init(color: tomato, location: 0.22),
                .init(color: tomato, location: 1),
            ],
            startPoint: UnitPoint(x: 0.25, y: 0),
            endPoint: UnitPoint(x: 0.75, y: 1)
        )
    }
}
