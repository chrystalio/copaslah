import AppKit
import SwiftData
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var modelContainer: ModelContainer?
    private var watcher: PasteboardWatcher?
    private var statusItem: NSStatusItem?
    private var popover: NSPopover?
    private var hotkey: HotkeyController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let container = makeModelContainer()
        modelContainer = container
        let store = ClipboardStore(context: container.mainContext)

        let watcher = PasteboardWatcher(store: store)
        watcher.start()
        self.watcher = watcher

        let hotkey = HotkeyController { [weak self] in
            self?.togglePopover()
        }
        self.hotkey = hotkey

        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = false
        popover.contentViewController = NSHostingController(
            rootView: ContentView(
                store: store,
                hotkey: hotkey,
                onCopy: { [weak self] payload in
                    switch payload {
                    case .text(let text):
                        self?.watcher?.write(text)
                    case .image(let data):
                        self?.watcher?.write(imageData: data)
                    }
                },
                onClose: { [weak self] in
                    self?.popover?.performClose(nil)
                }
            )
        )
        self.popover = popover

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            let menuBarIcon = NSImage(named: "MenuBarIcon")
            menuBarIcon?.isTemplate = true
            button.image = menuBarIcon
            button.setAccessibilityLabel("CopasLah")
            button.target = self
            button.action = #selector(togglePopover)
        }
        statusItem = item
        hotkey.start()
    }

    private func makeModelContainer() -> ModelContainer {
        do {
            return try ModelContainer(for: ClipboardItem.self)
        } catch {
            print("CopasLah: falling back to in-memory history (\(error))")
            let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
            return try! ModelContainer(for: ClipboardItem.self, configurations: configuration)
        }
    }

    @objc private func togglePopover() {
        guard let popover, let button = statusItem?.button else { return }

        if popover.isShown {
            popover.performClose(nil)
        } else {
            NSApp.activate()
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }
}
