import AppKit
import Carbon
import Observation

@MainActor
@Observable
final class HotkeyController {
    fileprivate nonisolated static let hotKeySignature: OSType = 0x43504C48
    fileprivate nonisolated static let hotKeyIdentifier: UInt32 = 1

    private(set) var shortcut: HotkeyShortcut
    private(set) var isShortcutRegistered = false

    private let onTrigger: () -> Void
    private let defaults: UserDefaults

    @ObservationIgnored private var hotKeyRef: EventHotKeyRef?
    @ObservationIgnored private var eventHandlerRef: EventHandlerRef?
    @ObservationIgnored private var isSuspended = false

    init(onTrigger: @escaping () -> Void, defaults: UserDefaults = .standard) {
        self.onTrigger = onTrigger
        self.defaults = defaults
        self.shortcut = HotkeyShortcut.load(from: defaults)
    }

    func start() {
        guard hotKeyRef == nil else { return }
        register(shortcut)
    }

    func stop() {
        unregisterHotKey()
        if let eventHandlerRef {
            RemoveEventHandler(eventHandlerRef)
            self.eventHandlerRef = nil
        }
        isSuspended = false
    }

    func suspend() {
        unregisterHotKey()
        isSuspended = true
    }

    func resume() {
        isSuspended = false
        guard hotKeyRef == nil else { return }
        register(shortcut)
    }

    @discardableResult
    func setShortcut(_ newShortcut: HotkeyShortcut) -> Bool {
        let isAlreadyActive = newShortcut == shortcut && !isSuspended && hotKeyRef != nil
        if isAlreadyActive { return true }

        unregisterHotKey()
        if register(newShortcut) {
            shortcut = newShortcut
            newShortcut.save(to: defaults)
            isSuspended = false
            return true
        }

        let shouldRestorePreviousShortcut = !isSuspended
        if shouldRestorePreviousShortcut {
            register(shortcut)
        }
        return false
    }

    // MARK: - Carbon handler

    /// Invoked by the Carbon event callback, which always runs on the main thread.
    fileprivate func handleHotKeyPress() {
        onTrigger()
    }

    private func installEventHandlerIfNeeded() -> Bool {
        guard eventHandlerRef == nil else { return true }

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            hotKeyEventHandler,
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &eventHandlerRef
        )
        if status != noErr {
            print("CopasLah: failed to install hotkey event handler (\(status))")
            return false
        }
        return true
    }

    @discardableResult
    private func register(_ shortcutToRegister: HotkeyShortcut) -> Bool {
        guard installEventHandlerIfNeeded() else { return false }
        var newHotKeyRef: EventHotKeyRef?
        let hotKeyID = EventHotKeyID(
            signature: Self.hotKeySignature,
            id: Self.hotKeyIdentifier
        )
        let status = RegisterEventHotKey(
            shortcutToRegister.keyCode,
            shortcutToRegister.modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &newHotKeyRef
        )
        guard status == noErr else {
            print("CopasLah: failed to register shortcut (\(status))")
            isShortcutRegistered = false
            return false
        }
        hotKeyRef = newHotKeyRef
        isShortcutRegistered = true
        return true
    }

    private func unregisterHotKey() {
        guard let hotKeyRef else { return }
        UnregisterEventHotKey(hotKeyRef)
        self.hotKeyRef = nil
        isShortcutRegistered = false
    }
}

private nonisolated func hotKeyEventHandler(
    _ callRef: EventHandlerCallRef?,
    _ event: EventRef?,
    _ userData: UnsafeMutableRawPointer?
) -> OSStatus {
    guard let event else { return noErr }

    var hotKeyID = EventHotKeyID()
    let status = GetEventParameter(
        event,
        EventParamName(kEventParamDirectObject),
        EventParamType(typeEventHotKeyID),
        nil,
        MemoryLayout<EventHotKeyID>.size,
        nil,
        &hotKeyID
    )
    guard status == noErr else { return noErr }

    let isCopasLahHotKey = hotKeyID.signature == HotkeyController.hotKeySignature
        && hotKeyID.id == HotkeyController.hotKeyIdentifier
    guard isCopasLahHotKey, let userData else { return noErr }

    let controller = Unmanaged<HotkeyController>.fromOpaque(userData).takeUnretainedValue()
    MainActor.assumeIsolated {
        controller.handleHotKeyPress()
    }
    return noErr
}
