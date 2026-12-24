import SwiftUI

/// Empress English colours: deep purple, magenta and amber.
enum Theme {
    static let background = Color(red: 0.10, green: 0.04, blue: 0.18)
    static let surface = Color(red: 0.17, green: 0.08, blue: 0.28)
    static let surfaceHigh = Color(red: 0.24, green: 0.12, blue: 0.37)
    static let magenta = Color(red: 0.84, green: 0.20, blue: 0.54)
    static let amber = Color(red: 0.96, green: 0.70, blue: 0.26)
    static let cream = Color(red: 0.99, green: 0.96, blue: 0.91)
    static let muted = Color(red: 0.78, green: 0.72, blue: 0.86)
    static let good = Color(red: 0.36, green: 0.82, blue: 0.56)
    static let bad = Color(red: 0.95, green: 0.38, blue: 0.42)

    static let backgroundGradient = LinearGradient(
        colors: [Color(red: 0.16, green: 0.05, blue: 0.27), background],
        startPoint: .top, endPoint: .bottom)

    static let buttonGradient = LinearGradient(colors: [amber, Color(red: 0.93, green: 0.52, blue: 0.22)],
                                               startPoint: .leading, endPoint: .trailing)
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title3.weight(.bold))
            .foregroundStyle(Color(red: 0.18, green: 0.08, blue: 0.02))
            .frame(maxWidth: .infinity, minHeight: 58)
            .background(Theme.buttonGradient, in: Capsule())
            .opacity(configuration.isPressed ? 0.85 : 1)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .foregroundStyle(Theme.cream)
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(Theme.surfaceHigh, in: Capsule())
            .overlay(Capsule().stroke(Theme.amber.opacity(0.4), lineWidth: 1))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}

extension View {
    func cardStyle() -> some View {
        padding(20)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).stroke(Theme.amber.opacity(0.25), lineWidth: 1))
    }
}

/// The crown mark used in the header and onboarding.
struct CrownMark: View {
    var size: CGFloat = 28
    var body: some View {
        Image(systemName: "crown.fill")
            .font(.system(size: size, weight: .bold))
            .foregroundStyle(Theme.amber)
            .shadow(color: Theme.amber.opacity(0.5), radius: 8)
    }
}
