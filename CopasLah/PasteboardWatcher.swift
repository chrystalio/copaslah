import AppKit

@MainActor
final class PasteboardWatcher {
    private let pasteboard: NSPasteboard
    private let store: ClipboardStore
    private var lastChangeCount: Int
    private var task: Task<Void, Never>?

    init(pasteboard: NSPasteboard = .general, store: ClipboardStore) {
        self.pasteboard = pasteboard
        self.store = store
        self.lastChangeCount = pasteboard.changeCount
    }

    func start() {
        guard task == nil else { return }
        task = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(500))
                guard !Task.isCancelled else { break }
                self?.poll()
            }
        }
    }

    func stop() {
        task?.cancel()
        task = nil
    }

    func write(_ text: String) {
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        lastChangeCount = pasteboard.changeCount
    }

    private func poll() {
        let currentChangeCount = pasteboard.changeCount
        guard currentChangeCount != lastChangeCount else { return }
        lastChangeCount = currentChangeCount
        store.capture(pasteboard.string(forType: .string))
    }
}
