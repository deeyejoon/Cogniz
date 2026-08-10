import SwiftUI

// Maps a tracked app's name to an SF Symbol + tint. Falls back to the app's
// first letter in a colored badge for anything not in the table, since the
// user can type in arbitrary app names via the + button. Colors here are
// muted/earthy rather than raw system colors, so a chip reads as a small
// accent against Background/Card instead of a neon sticker.
struct AppIconStyle {
    let symbol: String?
    let color: Color
}

let knownAppIcons: [String: AppIconStyle] = [
    "youtube": AppIconStyle(symbol: "play.fill", color: Color(hex: 0xB5533C)),
    "instagram": AppIconStyle(symbol: "camera.fill", color: Color(hex: 0xA6607E)),
    "netflix": AppIconStyle(symbol: "film.fill", color: Color(hex: 0x8C3B3B)),
    "tiktok": AppIconStyle(symbol: "music.note", color: Color(hex: 0x3E7A7A)),
    "twitter": AppIconStyle(symbol: "bird.fill", color: Color(hex: 0x4F6D8C)),
    "x": AppIconStyle(symbol: "xmark", color: Color(hex: 0x5C5044)),
    "facebook": AppIconStyle(symbol: "person.2.fill", color: Color(hex: 0x4F6D8C)),
    "snapchat": AppIconStyle(symbol: "camera.viewfinder", color: Color(hex: 0xC9A227)),
    "reddit": AppIconStyle(symbol: "person.3.fill", color: Color(hex: 0xC1652F)),
    "spotify": AppIconStyle(symbol: "music.note", color: Color(hex: 0x4C7A4C)),
    "safari": AppIconStyle(symbol: "safari.fill", color: Color(hex: 0x4F7BA6)),
    "messages": AppIconStyle(symbol: "message.fill", color: Color(hex: 0x5B8C6B)),
    "mail": AppIconStyle(symbol: "envelope.fill", color: Color(hex: 0x6E8CA0)),
    "discord": AppIconStyle(symbol: "bubble.left.and.bubble.right.fill", color: Color(hex: 0x6B5B95)),
    "twitch": AppIconStyle(symbol: "gamecontroller.fill", color: Color(hex: 0x7A5B95)),
    "pinterest": AppIconStyle(symbol: "pin.fill", color: Color(hex: 0xB23B3B)),
    "linkedin": AppIconStyle(symbol: "briefcase.fill", color: Color(hex: 0x3D6B8C)),
    "hulu": AppIconStyle(symbol: "tv.fill", color: Color(hex: 0x5B8C6B)),
    "amazon": AppIconStyle(symbol: "cart.fill", color: Color(hex: 0xC1852F)),
]

func iconStyle(for app: String) -> AppIconStyle {
    knownAppIcons[app.lowercased()] ?? AppIconStyle(symbol: nil, color: .cognizSecondary)
}

// Circular "stamped seal" icon — a thin ink ring around a filled disc.
struct AppIconView: View {
    let name: String
    var size: CGFloat = 34

    var body: some View {
        let style = iconStyle(for: name)

        ZStack {
            Circle()
                .fill(style.color)
            Circle()
                .strokeBorder(Color.cognizTextPrimary.opacity(0.18), lineWidth: 1)

            if let symbol = style.symbol {
                Image(systemName: symbol)
                    .font(.system(size: size * 0.42, weight: .medium))
                    .foregroundStyle(.white)
            } else {
                Text(String(name.prefix(1)).uppercased())
                    .font(.system(size: size * 0.4).weight(.bold))
                    .foregroundStyle(.white)
            }
        }
        .frame(width: size, height: size)
    }
}
