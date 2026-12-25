//
//  ContentView.swift
//  CopasLah
//
//  Created by Kristoff on 25/12/26.
//

import SwiftData
import SwiftUI

struct ContentView: View {
    @Bindable var store: ClipboardStore
    let onCopy: (String) -> Void
    let onClose: () -> Void

    @State private var searchText = ""
    @State private var selectedID: ClipboardItem.ID?
    @State private var launchAtLogin = LaunchAtLogin.isEnabled
    @FocusState private var searchFocused: Bool

    private var filteredItems: [ClipboardItem] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return store.items }
        return store.items.filter { $0.text.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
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

            if filteredItems.isEmpty {
                Text(store.items.isEmpty ? "No clipboard history yet." : "No matches.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 2) {
                        ForEach(filteredItems) { item in
                            itemRow(item)
                        }
                    }
                }
            }

            Divider()

            HStack {
                Button("Clear History") {
                    store.clear()
                    selectedID = nil
                }
                .disabled(store.items.isEmpty)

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
        }
        .padding()
        .frame(width: 360, height: 420)
        .onExitCommand {
            onClose()
        }
        .onChange(of: searchText) {
            selectedID = nil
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

    private func itemRow(_ item: ClipboardItem) -> some View {
        Button {
            copy(item)
        } label: {
            Text(item.text)
                .lineLimit(2)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 6)
                .padding(.horizontal, 8)
                .background(selectedID == item.id ? Color.accentColor.opacity(0.2) : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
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
            return
        }

        let nextIndex = min(max(index + delta, 0), items.count - 1)
        selectedID = items[nextIndex].id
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
