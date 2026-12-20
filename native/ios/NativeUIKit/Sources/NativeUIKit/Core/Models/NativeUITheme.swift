/// An sRGB color with components in `0...1`, free of any UI framework.
public struct RGBAColor: Equatable, Hashable, Sendable {
    public var red: Double
    public var green: Double
    public var blue: Double
    public var alpha: Double

    /// Creates a color from components in `0...1`.
    public init(red: Double, green: Double, blue: Double, alpha: Double = 1) {
        self.red = red
        self.green = green
        self.blue = blue
        self.alpha = alpha
    }

    /// Creates a color from a 32-bit ARGB value, e.g. `0xFF6750A4`.
    public init(argb: UInt32) {
        self.init(
            red: Double((argb >> 16) & 0xFF) / 255,
            green: Double((argb >> 8) & 0xFF) / 255,
            blue: Double(argb & 0xFF) / 255,
            alpha: Double((argb >> 24) & 0xFF) / 255
        )
    }
}

/// Light / dark choice for presented UI.
public enum Appearance: String, Sendable, CaseIterable {
    /// Follow the host app (default).
    case system
    case light
    case dark
}

/// Visual overrides for presented UI. Every field is optional: `nil` inherits from the host app.
/// The host app's global appearance is never changed.
public struct NativeUITheme: Equatable, Sendable {
    /// Accent color for buttons and selection. `nil` uses the host tint.
    public var tintColor: RGBAColor?
    /// Light / dark override. `.system` follows the host.
    public var appearance: Appearance

    /// Creates a theme. The default value inherits everything from the host.
    public init(tintColor: RGBAColor? = nil, appearance: Appearance = .system) {
        self.tintColor = tintColor
        self.appearance = appearance
    }

    /// Returns this theme with non-default values from `override` applied on top.
    public func merged(with override: NativeUITheme?) -> NativeUITheme {
        guard let override else { return self }
        return NativeUITheme(
            tintColor: override.tintColor ?? tintColor,
            appearance: override.appearance == .system ? appearance : override.appearance
        )
    }
}
