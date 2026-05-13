import SwiftUI

@main
struct SwitchHostApp: App {
    @State private var appState = AppState()
    @State private var helperClient = PrivilegedHelperClient()

    var body: some Scene {
        Window("SwitchHost", id: "main") {
            MainWindowView()
                .environment(appState)
                .environmentObject(helperClient)
                .onAppear {
                    appState.load()
                    appState.helperClient = helperClient
                }
        }
        .windowStyle(.titleBar)
        .windowToolbarStyle(.unified)
        .defaultSize(width: 700, height: 500)
        .commands {
            CommandGroup(replacing: .undoRedo) {
                Button("撤销") {
                    Task { @MainActor in appState.undo() }
                }
                .keyboardShortcut("z", modifiers: .command)
                .disabled(!appState.canUndo)
            }
        }

        MenuBarExtra {
            MenuBarView()
                .environment(appState)
                .environmentObject(helperClient)
        } label: {
            ZStack(alignment: .topTrailing) {
                Image(systemName: "network.badge.shield.half.filled")
                if appState.hasUnappliedChanges {
                    Circle()
                        .fill(Color.orange)
                        .frame(width: 6, height: 6)
                        .offset(x: 3, y: -4)
                }
            }
        }
        .menuBarExtraStyle(.menu)
    }
}
