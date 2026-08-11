import SwiftUI

extension Color {
    init(hex: UInt32) {
        let r = Double((hex >> 16) & 0xFF) / 255
        let g = Double((hex >> 8) & 0xFF) / 255
        let b = Double(hex & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }

    static let cognizBackground = Color(red: 0.039, green: 0.055, blue: 0.078)
    static let cognizCard = Color(red: 0.071, green: 0.086, blue: 0.122)
    static let cognizAccent = Color(red: 0.184, green: 0.502, blue: 1.0)
    static let cognizTextPrimary = Color(red: 0.929, green: 0.945, blue: 0.969)
    static let cognizTextSecondary = Color(red: 0.494, green: 0.549, blue: 0.639)

    // The following weren't part of the original theme — added for the
    // totals bars, icon rings, and dividers introduced since. Derived to
    // sit naturally alongside the five colors above rather than guessed
    // independently.

    // A duller, desaturated version of cognizAccent — inactive fills.
    static let cognizAccentMuted = Color(red: 0.42, green: 0.55, blue: 0.72)

    // A step up from cognizCard — small secondary surfaces/highlights.
    static let cognizSecondary = Color(red: 0.11, green: 0.13, blue: 0.18)

    // Hairline dividers between rows.
    static let cognizDivider = Color(red: 0.14, green: 0.16, blue: 0.20)
}
