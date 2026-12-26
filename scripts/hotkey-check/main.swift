import AppKit
import Carbon

var failures = 0
func check(_ condition: Bool, _ message: String) {
    if condition { print("PASS: \(message)") } else { print("FAIL: \(message)"); failures += 1 }
}

let suite = "id.my.krisdev.CopasLah.hotkey-check"
let defaults = UserDefaults(suiteName: suite)!
defaults.removePersistentDomain(forName: suite)

check(HotkeyShortcut.defaultShortcut.keyCode == UInt32(kVK_ANSI_V), "default keyCode is V")
check(HotkeyShortcut.defaultShortcut.modifiers == UInt32(optionKey | shiftKey), "default modifiers are option+shift")
check(HotkeyShortcut.defaultShortcut.displayString == "⌥⇧V", "default display is ⌥⇧V")

check(HotkeyShortcut.load(from: defaults) == HotkeyShortcut.defaultShortcut, "absent defaults loads default")

let custom = HotkeyShortcut(keyCode: 0, modifiers: UInt32(cmdKey))
custom.save(to: defaults)
check(HotkeyShortcut.load(from: defaults) == custom, "roundtrips keyCode 0 through defaults")

HotkeyShortcut.resetStored(in: defaults)
check(HotkeyShortcut.load(from: defaults) == HotkeyShortcut.defaultShortcut, "reset restores default")

let spaceShortcut = HotkeyShortcut(keyCode: UInt32(kVK_Space), modifiers: UInt32(cmdKey))
check(spaceShortcut.displayString == "⌘Space", "special key label and modifier symbol")

func keyEvent(_ modifiers: NSEvent.ModifierFlags, keyCode: UInt16) -> NSEvent {
    NSEvent.keyEvent(
        with: .keyDown, location: .zero, modifierFlags: modifiers, timestamp: 0,
        windowNumber: 0, context: nil, characters: "", charactersIgnoringModifiers: "",
        isARepeat: false, keyCode: keyCode
    )!
}
check(HotkeyShortcut(from: keyEvent([.option, .shift], keyCode: 9)) == HotkeyShortcut.defaultShortcut, "event converts option+shift+V")
check(HotkeyShortcut(from: keyEvent([], keyCode: 9)) == nil, "event without modifier is rejected")
check(HotkeyShortcut(from: keyEvent([.shift], keyCode: 9)) == nil, "shift-only event is rejected")
check(HotkeyShortcut(from: keyEvent([.command, .capsLock], keyCode: 0)) == HotkeyShortcut(keyCode: 0, modifiers: UInt32(cmdKey)), "caps lock ignored, keyCode 0 accepted")

if failures > 0 { exit(1) }
print("ALL PASS")
