import SwiftUI

extension Color {
    init(hex: UInt32) {
        let r = Double((hex >> 16) & 0xFF) / 255
        let g = Double((hex >> 8) & 0xFF) / 255
        let b = Double(hex & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }

    // Background — light beige.
    static let cognizBackground = Color(hex: 0xF4EEDF)

    // Card — a shade deeper beige, for surfaces.
    static let cognizCard = Color(hex: 0xE9DFC4)

    // Accent — light green. Active states, controls, the CTA button.
    static let cognizAccent = Color(hex: 0x8FB996)

    // Accent muted — a paler green, for inactive fills and secondary marks.
    static let cognizAccentMuted = Color(hex: 0xC3D9C4)

    // Secondary — a deeper beige/tan, for small secondary highlights.
    static let cognizSecondary = Color(hex: 0xD8C79A)

    // Text primary — warm near-black.
    static let cognizTextPrimary = Color(hex: 0x332B22)

    // Text secondary — muted brown-tan.
    static let cognizTextSecondary = Color(hex: 0x87795F)

    // Divider — hairline borders.
    static let cognizDivider = Color(hex: 0xE0D3AE)
}
