//
//  ContentView.swift
//  CopasLah
//
//  Created by Kristoff on 25/12/26.
//

import AppKit
import Carbon
import SwiftData
import SwiftUI

struct ContentView: View {
    @Bindable var store: ClipboardStore
    let hotkey: HotkeyController
    let onCopy: (ClipboardCopyPayload) -> Void
    let onClose: () -> Void

    private static let releasesURL = URL(string: "https://github.com/chrystalio/copaslah/releases/latest")
    private static let appVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "unknown"

    @State private var searchText = ""
    @State private var selectedID: ClipboardItem.ID?
    @State private var scrollRequest: ClipboardItem.ID?
    @State private var keyboardPointerLocation: CGPoint?
    @State private var launchAtLogin = LaunchAtLogin.isEnabled
    @State private var isRecordingShortcut = false
    @State private var shortcutError: String?
    @State private var shortcutEventMonitor: Any?
    @FocusState private var searchFocused: Bool

    private var trimmedQuery: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var filteredItems: [ClipboardItem] {
        let query = trimmedQuery
        guard !query.isEmpty else { return store.items }
        return store.items.filter { $0.text.localizedCaseInsensitiveContains(query) }
    }

    private func itemCountLabel(filteredCount: Int) -> String {
        let total = store.items.count
        if trimmedQuery.isEmpty {
            return total == 1 ? "1 item" : "\(total) items"
        }
        return "\(filteredCount) of \(total)"
    }

    var body: some View {
        let items = filteredItems
        let lastID = items.last?.id

        VStack(alignment: .leading, spacing: 8) {
            TextField("Search", text: $searchText)
                .textFieldStyle(.roundedBorder)
                .focused($searchFocused)
                .onSubmit {
                    copySelected()
                }
                .onKeyPress(.downArrow) {
                    moveSelection(1)
                    return .handled
                }
                .onKeyPress(.upArrow) {
                    moveSelection(-1)
                    return .handled
                }
                .padding(.horizontal)

            if items.isEmpty {
                Text(store.items.isEmpty ? "No clipboard history yet." : "No matches.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.horizontal)
            } else {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 0) {
                            ForEach(items) { item in
                                itemRow(item, isLast: item.id == lastID)
                                    .id(item.id)
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .onChange(of: scrollRequest) {
                        guard let scrollRequest else { return }
                        withAnimation(.easeInOut(duration: 0.15)) {
                            proxy.scrollTo(scrollRequest, anchor: nil)
                        }
                    }
                }
            }

            VStack(spacing: 0) {
                Divider()

                Group {
                    if isRecordingShortcut {
                        HStack(spacing: 8) {
                            Text(shortcutError ?? "Press a shortcut…")
                            Spacer(minLength: 8)
                            Text("Esc to cancel")
                                .foregroundStyle(.secondary)
                        }
                        .font(.caption)
                        .lineLimit(1)
                        .frame(minHeight: 24)
                        .accessibilityElement(children: .combine)
                    } else {
                        HStack(spacing: 4) {
                            Text(itemCountLabel(filteredCount: items.count))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                                .lineLimit(1)
                                .fixedSize()

                            Spacer(minLength: 8)

                            Button {
                                store.clear()
                                selectedID = nil
                                scrollRequest = nil
                            } label: {
                                Image(systemName: "trash")
                                    .frame(width: 24, height: 24)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.borderless)
                            .disabled(store.items.isEmpty)
                            .help("Clear History")
                            .accessibilityLabel("Clear History")

                            Menu {
                                Picker("History Limit", selection: $store.historyLimit) {
                                    ForEach([50, 100, 200, 500], id: \.self) { limit in
                                        Text("\(limit) items").tag(limit)
                                    }
                                }

                                Divider()

                                Toggle(
                                    "Launch at Login",
                                    isOn: Binding(
                                        get: { launchAtLogin },
                                        set: { setLaunchAtLogin($0) }
                                    )
                                )

                                Divider()

                                Button(shortcutMenuTitle) {
                                    beginShortcutRecording()
                                }

                                Button("Reset to Default") {
                                    resetShortcut()
                                }

                                Divider()

                                Button("Check for Updates…") {
                                    if let url = Self.releasesURL {
                                        NSWorkspace.shared.open(url)
                                    }
                                }

                                Text("Version \(Self.appVersion)")
                            } label: {
                                Image(systemName: "gearshape")
                                    .frame(width: 24, height: 24)
                                    .contentShape(Rectangle())
                            }
                            .menuStyle(.borderlessButton)
                            .menuIndicator(.hidden)
                            .fixedSize()
                            .help("Settings")
                            .accessibilityLabel("Settings")

                            Button {
                                NSApp.terminate(nil)
                            } label: {
                                Image(systemName: "power")
                                    .frame(width: 24, height: 24)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.borderless)
                            .help("Quit CopasLah")
                            .accessibilityLabel("Quit CopasLah")
                        }
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 6)
                .background(
                    LinearGradient(
                        colors: [Color.primary.opacity(0), Color.primary.opacity(0.08)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            }
        }
        .padding(.top, 12)
        .frame(width: 360, height: 420)
        .onExitCommand {
            onClose()
        }
        .onChange(of: searchText) {
            selectedID = nil
            scrollRequest = nil
        }
        .onAppear {
            launchAtLogin = LaunchAtLogin.isEnabled
        }
        .task {
            searchFocused = true
        }
        .onDisappear {
            if isRecordingShortcut { cancelShortcutRecording() }
        }
    }

    private var shortcutMenuTitle: String {
        let label = hotkey.shortcut.displayString
        return hotkey.isShortcutRegistered
            ? "Record Shortcut… (\(label))"
            : "Record Shortcut… (\(label) — unavailable)"
    }

    private func beginShortcutRecording() {
        guard !isRecordingShortcut else { return }
        shortcutError = nil
        isRecordingShortcut = true
        searchFocused = false
        hotkey.suspend()
        shortcutEventMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged]) { event in
            handleShortcutEvent(event)
        }
    }

    private func cancelShortcutRecording() {
        stopShortcutMonitor()
        hotkey.resume()
        isRecordingShortcut = false
        shortcutError = nil
        searchFocused = true
    }

    private func stopShortcutMonitor() {
        if let monitor = shortcutEventMonitor {
            NSEvent.removeMonitor(monitor)
        }
        shortcutEventMonitor = nil
    }

    private func handleShortcutEvent(_ event: NSEvent) -> NSEvent? {
        if event.type == .flagsChanged { return event }
        let hasModifier = !event.modifierFlags.intersection([.command, .option, .control, .shift]).isEmpty
        if event.keyCode == UInt16(kVK_Escape), !hasModifier {
            cancelShortcutRecording()
            return nil
        }
        guard let candidate = HotkeyShortcut(from: event) else { return nil }
        if hotkey.setShortcut(candidate) {
            stopShortcutMonitor()
            isRecordingShortcut = false
            shortcutError = nil
            searchFocused = true
        } else {
            shortcutError = "Couldn't register that shortcut."
        }
        return nil
    }

    private func resetShortcut() {
        if hotkey.setShortcut(.defaultShortcut) {
            shortcutError = nil
        } else {
            beginShortcutRecording()
            shortcutError = "Couldn't restore \(HotkeyShortcut.defaultShortcut.displayString) — press a new shortcut."
        }
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        do {
            try LaunchAtLogin.setEnabled(enabled)
        } catch {
            print("CopasLah: failed to update Launch at Login (\(error))")
        }
        launchAtLogin = LaunchAtLogin.isEnabled
    }

    private func itemRow(_ item: ClipboardItem, isLast: Bool) -> some View {
        let isImage = item.isImage
        return Button {
            copy(item)
        } label: {
            HStack(alignment: isImage ? .center : .firstTextBaseline, spacing: 8) {
                if isImage {
                    imageRowLabel(item)
                } else {
                    Text(item.text)
                        .lineLimit(2)
                        .truncationMode(.tail)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                TimelineView(.everyMinute) { context in
                    Text(Self.relativeTimestamp(for: item.createdAt, now: context.date))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize()
                }
            }
            .padding(.vertical, 8)
            .padding(.horizontal)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(selectedID == item.id ? Color.accentColor.opacity(0.2) : Color.clear)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .overlay(alignment: .bottom) {
            if !isLast {
                Divider()
            }
        }
        .onHover { hovering in
            if hovering, NSEvent.mouseLocation != keyboardPointerLocation {
                selectedID = item.id
            }
        }
    }

    @ViewBuilder
    private func imageRowLabel(_ item: ClipboardItem) -> some View {
        HStack(spacing: 8) {
            if let thumbnailData = item.thumbnailData, let thumbnail = NSImage(data: thumbnailData) {
                Image(nsImage: thumbnail)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(width: 40, height: 40)
                    .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            } else {
                Image(systemName: "photo")
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .frame(width: 40, height: 40)
            }
            Text(imageCaption(item))
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func imageCaption(_ item: ClipboardItem) -> String {
        guard let width = item.imageWidth, let height = item.imageHeight else { return "Image" }
        return "Image · \(width)×\(height)"
    }

    private static func relativeTimestamp(for date: Date, now: Date) -> String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        formatter.dateTimeStyle = .named
        let isWithinCurrentMinute = now.timeIntervalSince(date) < 60
        return formatter.localizedString(for: isWithinCurrentMinute ? now : date, relativeTo: now)
    }

    private func copy(_ item: ClipboardItem) {
        if let imageData = item.imageData {
            onCopy(.image(imageData))
        } else {
            onCopy(.text(item.text))
        }
        onClose()
    }

    private func copySelected() {
        guard let selectedID,
              let item = filteredItems.first(where: { $0.id == selectedID })
        else { return }
        copy(item)
    }

    private func moveSelection(_ delta: Int) {
        let items = filteredItems
        guard !items.isEmpty else { return }

        guard let currentID = selectedID,
              let index = items.firstIndex(where: { $0.id == currentID })
        else {
            selectedID = delta > 0 ? items.first?.id : items.last?.id
            scrollRequest = selectedID
            keyboardPointerLocation = NSEvent.mouseLocation
            return
        }

        let nextIndex = min(max(index + delta, 0), items.count - 1)
        selectedID = items[nextIndex].id
        scrollRequest = selectedID
        keyboardPointerLocation = NSEvent.mouseLocation
    }
}

#Preview {
    let container = try! ModelContainer(
        for: ClipboardItem.self,
        configurations: ModelConfiguration(isStoredInMemoryOnly: true)
    )
    let store = ClipboardStore(context: container.mainContext)
    store.capture("Hello from CopasLah")
    store.capture("A second copied snippet")
    return ContentView(
        store: store,
        hotkey: HotkeyController(onTrigger: {}),
        onCopy: { _ in },
        onClose: {}
    )
}
