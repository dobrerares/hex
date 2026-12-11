import CoreGraphics

/// The Hex menu's Compact keyboard (`FullKeyboardSettings.compactKeyboard`): an iPhone's keys
/// with no suggestion strip and no number row above them, and the Hex key inside the space
/// bar. Dictation, the emoji panel and the clipboard bring the strip back while they show,
/// within the same height (`KeyboardMetrics.fitted(toHeight:)`), and a number pad keeps it.
nonisolated extension KeyboardMetrics {
    /// These metrics with no strip: row 1 starts `stripGap` below the keyboard's top, the room
    /// its touch targets reach up into.
    func compacted() -> KeyboardMetrics {
        var m = rebuilt(stripHeight: 0, stripBottom: Self.stripGap)
        m.appleBar = false
        m.numberRowHeight = 0
        return m
    }
}

nonisolated extension KeyboardLayout {
    /// The Hex key in the space bar's trailing end, a letter wide: the space bar's keycap gives
    /// up that end with no gap, and the plane draws the two as one keycap
    /// (`spaceKeycap(for:)`), so the mark sits on the space bar.
    static func addHexKeyInSpace(
        to drawn: inout [(kind: KeyKind, row: Int, frame: CGRect, label: String, shifted: String?)],
        keyWidth: CGFloat
    ) {
        guard let i = drawn.firstIndex(where: { $0.kind == .space && $0.row == 3 }) else { return }
        let space = drawn[i].frame
        guard space.width >= 2 * keyWidth else { return }
        drawn[i] = (.space, 3, CGRect(x: space.minX, y: space.minY, width: space.width - keyWidth, height: space.height), "space", nil)
        drawn.append((.hex, 3, CGRect(x: space.maxX - keyWidth, y: space.minY, width: keyWidth, height: space.height), "hex", nil))
    }

    /// The space bar's drawn keycap: its own frame, with the Hex key's where that sits inside it.
    func spaceKeycap(for space: KeyboardKey) -> CGRect {
        guard hexPlacement == .inSpace, let hex = key(.hex), hex.row == space.row else { return space.frame }
        return space.frame.union(hex.frame)
    }
}
