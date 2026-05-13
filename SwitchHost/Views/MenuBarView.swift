import SwiftUI

struct MenuBarView: View {
    @Environment(AppState.self) private var appState
    @EnvironmentObject private var helperClient: PrivilegedHelperClient

    var body: some View {
        @Bindable var state = appState

        if appState.groups.isEmpty {
            Text("暂无分组")
                .foregroundStyle(.secondary)
        } else {
            ForEach($state.groups) { $group in
                Toggle(group.name, isOn: $group.enabled)
                    .onChange(of: group.enabled) { _, _ in
                        appState.save()
                    }
            }
        }

        Divider()

        Toggle("自动应用", isOn: $state.autoApply)

        Divider()

        Button("打开 SwitchHost...") {
            NSApp.activate(ignoringOtherApps: true)
            NSApp.windows.first?.makeKeyAndOrderFront(nil)
        }

        Divider()

        Button("退出") {
            NSApp.terminate(nil)
        }
    }
}
