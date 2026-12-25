//
//  ContentView.swift
//  CopasLah
//
//  Created by Kristoff on 25/12/26.
//

import SwiftUI

struct ContentView: View {
    var onClose: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("CopasLah")
                .font(.headline)
            Text("Clipboard history appears here.")
                .foregroundStyle(.secondary)

            Divider()

            HStack {
                Button("Close") {
                    onClose()
                }
                Spacer()
                Button("Quit") {
                    NSApp.terminate(nil)
                }
            }
        }
        .padding()
        .frame(width: 320, height: 200)
        .onExitCommand {
            onClose()
        }
    }
}

#Preview {
    ContentView()
}
