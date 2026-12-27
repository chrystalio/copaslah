import AppKit
import Carbon
import XCTest
@testable import CopasLahCore

final class HotkeyShortcutTests: XCTestCase {
    private let suiteName = "id.my.krisdev.CopasLah.tests.hotkey"
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: suiteName)!
        defaults.removePersistentDomain(forName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        super.tearDown()
    }

    private func keyEvent(_ modifiers: NSEvent.ModifierFlags, keyCode: UInt16) -> NSEvent {
        NSEvent.keyEvent(
            with: .keyDown, location: .zero, modifierFlags: modifiers, timestamp: 0,
            windowNumber: 0, context: nil, characters: "", charactersIgnoringModifiers: "",
            isARepeat: false, keyCode: keyCode
        )!
    }

    func testDefaultShortcut() {
        XCTAssertEqual(HotkeyShortcut.defaultShortcut.keyCode, UInt32(kVK_ANSI_V))
        XCTAssertEqual(HotkeyShortcut.defaultShortcut.modifiers, UInt32(optionKey | shiftKey))
        XCTAssertEqual(HotkeyShortcut.defaultShortcut.displayString, "⌥⇧V")
    }

    func testLoadReturnsDefaultWhenAbsentAndRestoresAfterReset() {
        XCTAssertEqual(HotkeyShortcut.load(from: defaults), HotkeyShortcut.defaultShortcut)

        let custom = HotkeyShortcut(keyCode: 0, modifiers: UInt32(cmdKey))
        custom.save(to: defaults)
        XCTAssertEqual(HotkeyShortcut.load(from: defaults), custom)

        HotkeyShortcut.resetStored(in: defaults)
        XCTAssertEqual(HotkeyShortcut.load(from: defaults), HotkeyShortcut.defaultShortcut)
    }

    func testDisplayStringForSpecialKey() {
        let space = HotkeyShortcut(keyCode: UInt32(kVK_Space), modifiers: UInt32(cmdKey))
        XCTAssertEqual(space.displayString, "⌘Space")
    }

    func testEventConversion() {
        XCTAssertEqual(
            HotkeyShortcut(from: keyEvent([.option, .shift], keyCode: 9)),
            HotkeyShortcut.defaultShortcut
        )
        XCTAssertNil(HotkeyShortcut(from: keyEvent([], keyCode: 9)))
        XCTAssertNil(HotkeyShortcut(from: keyEvent([.shift], keyCode: 9)))
        XCTAssertEqual(
            HotkeyShortcut(from: keyEvent([.command, .capsLock], keyCode: 0)),
            HotkeyShortcut(keyCode: 0, modifiers: UInt32(cmdKey))
        )
    }
}
