import SwiftUI
import AppKit

extension Color {
    /// Soft, aesthetic pastel lavender/purple accent for Glide.
    public static let glideAccent = Color(red: 0.56, green: 0.48, blue: 0.92)

    /// Clean, solid-feel surface background that adapts to System, Light, and Dark modes without wallpaper bleed-through.
    public static let glideBackground = Color(nsColor: NSColor(name: nil) { appearance in
        let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        return isDark
            ? NSColor(red: 0.11, green: 0.11, blue: 0.13, alpha: 1.0)
            : NSColor(red: 0.96, green: 0.96, blue: 0.97, alpha: 1.0)
    })

    /// Elevated card surface for grouped controls.
    public static let glideCardFill = Color(nsColor: NSColor(name: nil) { appearance in
        let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        return isDark
            ? NSColor.white.withAlphaComponent(0.055)
            : NSColor.white.withAlphaComponent(0.88)
    })

    /// Subtle 1pt card border stroke.
    public static let glideCardBorder = Color(nsColor: NSColor(name: nil) { appearance in
        let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        return isDark
            ? NSColor.white.withAlphaComponent(0.09)
            : NSColor.black.withAlphaComponent(0.07)
    })
}

extension GestureConfiguration {
    /// Resolves the SwiftUI ColorScheme matching the configured appearance mode (`system`, `light`, or `dark`).
    public var colorScheme: ColorScheme? {
        switch appearanceMode {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }
}


