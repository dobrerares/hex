import Foundation

/// Settings › Labs › Your tweaks › Autocorrect strength: how sure Spatial autocorrect must be
/// before it replaces what you typed. The decoder replaces a word only when its best reading
/// beats what you typed by a margin (`autoMargin`, 2 nats; `validMargin`, 7 when what you typed
/// is itself a word, so a real word is rarely rewritten); the strength scales those margins.
/// 0.5, the middle, keeps the tuned margins; 0 (Careful) asks half again as much; 1 (Bold)
/// asks 60% as much. Accent-only fixes ("esta" -> "está") keep their own margin.
nonisolated extension TypingDecoder.Parameters {
    static let defaultStrength = 0.5

    /// The margins' factor for `strength`, 1.5 at 0 through 1 at 0.5 to 0.6 at 1.
    static func marginFactor(strength: Double) -> Double {
        let s = min(max(strength, 0), 1)
        return s <= 0.5 ? 1.5 - s : 1 - 0.8 * (s - 0.5)
    }

    /// These parameters with their replacement margins scaled for `strength`.
    func withStrength(_ strength: Double) -> Self {
        var p = self
        let factor = Self.marginFactor(strength: strength)
        p.autoMargin *= factor
        p.validMargin *= factor
        p.contextualValidMargin *= factor
        return p
    }
}
