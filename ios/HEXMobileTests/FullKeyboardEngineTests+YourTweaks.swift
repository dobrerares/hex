import XCTest
@testable import HEX

/// Settings › Labs › Your tweaks on the keys: Gboard delete.
extension FullKeyboardEngineTests {
    /// Gboard delete: a held delete moves on to whole words at 0.85 s, when Apple's would only
    /// speed up; off, words still wait for 1.4 s.
    func testGboardDeleteTakesWholeWordsSooner() {
        engine.gboardDelete = true
        type("one two three")
        down(1, .delete)
        XCTAssertEqual(target.text, "one two thre")
        engine.repeatDelete(heldFor: FullKeyboardEngine.repeatDelay)
        XCTAssertEqual(target.text, "one two thr")
        engine.repeatDelete(heldFor: FullKeyboardEngine.gboardWordDeleteAfter)
        XCTAssertEqual(target.text, "one two ")
        engine.repeatDelete(heldFor: FullKeyboardEngine.gboardWordDeleteAfter)
        XCTAssertEqual(target.text, "one ")
        up(1, .delete)

        engine.gboardDelete = false
        down(2, .delete)
        engine.repeatDelete(heldFor: FullKeyboardEngine.gboardWordDeleteAfter)
        XCTAssertEqual(target.text, "o", "off: two letters a tick until 1.4 s")
        up(2, .delete)
    }
}
