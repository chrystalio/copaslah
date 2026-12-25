import AppKit
import SwiftUI

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let store = ClipboardStore()
    private var watcher: PasteboardWatcher?
    private var statusItem: NSStatusItem?
    private var popover: NSPopover?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let watcher = PasteboardWatcher(store: store)
        watcher.start()
        self.watcher = watcher

        let popover = NSPopover()
        popover.behavior = .transient
        popover.animates = false
        popover.contentViewController = NSHostingController(
            rootView: ContentView(
                store: store,
                onCopy: { [weak self] text in
                    self?.watcher?.write(text)
                },
                onClose: { [weak self] in
                    self?.popover?.performClose(nil)
                }
            )
        )
        self.popover = popover

        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            button.image = NSImage(
                systemSymbolName: "doc.on.clipboard",
                accessibilityDescription: "CopasLah"
            )
            button.target = self
            button.action = #selector(togglePopover)
        }
        statusItem = item
    }

    @objc private func togglePopover() {
        guard let popover, let button = statusItem?.button else { return }

        if popover.isShown {
            popover.performClose(nil)
        } else {
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            NSApp.activate()
        }
    }
}
