import CoreGraphics

/// Settings › Keyboard › Gboard layout: an iPhone's keys in Gboard's (Android) proportions
/// rather than Apple's. Taller keycaps with tighter gaps between them, shift and delete a
/// pitch and a half wide so row 3's letters sit on row 1's columns, and a bottom row of
/// 123 and return a pitch and a half each, with every other key (the globe, emoji, the Hex
/// key, and Comma and period keys' comma and period) one letter wide beside the space bar.
/// The iPad and the Duo keep Apple's rows.
nonisolated extension KeyboardMetrics {
    /// Gboard's keycap corners: rounder than a square, flatter than Apple's 7.9 pt.
    static let gboardCornerRadius: CGFloat = 6

    /// These metrics with Gboard's keys: the strip and the room under row 4 are kept, so the
    /// strip, the prediction bar and iOS's globe band sit where they did.
    func gboarded(_ orientation: KeyboardOrientation, phoneSize: KeyboardPhoneSize) -> KeyboardMetrics {
        let landscape = orientation == .landscape
        let keyHeight: CGFloat = switch (landscape, phoneSize) {
        case (true, _): 34
        case (false, .homeButton): 43
        case (false, .regular): 45
        case (false, .large): 48
        }
        var m = KeyboardMetrics(
            side: landscape ? max(side, 4) : 3, gap: 5, rowGap: landscape ? 6 : 9, keyHeight: keyHeight,
            stripTop: stripTop, stripHeight: stripHeight, stripBottom: stripBottom,
            keysTop: keysTop, keysBottom: keysBottom, cornerRadius: Self.gboardCornerRadius,
            numberRowHeight: numberRowHeight
        )
        m.appleBar = appleBar
        m.gboard = true
        return m
    }
}

nonisolated extension KeyboardLayout {
    /// Gboard's shift, delete, 123 and return, in letter pitches (less one gap): with row 3's
    /// seven letters between shift and delete, the row is ten pitches, as rows 1 and 2.
    static let gboardModifierPitches: CGFloat = 1.5
}
