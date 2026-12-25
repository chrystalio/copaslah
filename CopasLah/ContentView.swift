//
//  ContentView.swift
//  CopasLah
//
//  Created by Kristoff on 25/12/26.
//

import AppKit
import SwiftData
import SwiftUI

struct ContentView: View {
    @Bindable var store: ClipboardStore
    let onCopy: (String) -> Void
    let onClose: () -> Void

    @State private var searchText = ""
    @State private var selectedID: ClipboardItem.ID?
    @State private var scrollRequest: ClipboardItem.ID?
    @State private var keyboardPointerLocation: CGPoint?
    @State private var launchAtLogin = LaunchAtLogin.isEnabled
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

            Divider()

            HStack {
                Button("Clear History") {
                    store.clear()
                    selectedID = nil
                    scrollRequest = nil
                }
                .disabled(store.items.isEmpty)

                Text(itemCountLabel(filteredCount: items.count))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .fixedSize()

                Spacer()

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
                } label: {
                    Image(systemName: "gearshape")
                }
                .menuStyle(.borderlessButton)
                .fixedSize()

                Button("Quit") {
                    NSApp.terminate(nil)
                }
            }
            .padding(.horizontal)
        }
        .padding(.vertical)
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
        Button {
            copy(item)
        } label: {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(item.text)
                    .lineLimit(2)
                    .truncationMode(.tail)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(item.createdAt, style: .relative)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize()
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

    private func copy(_ item: ClipboardItem) {
        onCopy(item.text)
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
    return ContentView(store: store, onCopy: { _ in }, onClose: {})
}
