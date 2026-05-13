import SwiftUI

struct GroupListView: View {
    @Environment(AppState.self) private var appState
    @Binding var selectedGroupID: UUID?
    @State private var showAddGroup = false
    @State private var newGroupName = ""
    @State private var editingGroup: HostGroup?

    var body: some View {
        @Bindable var state = appState

        List(selection: $selectedGroupID) {
            ForEach($state.groups) { $group in
                GroupRow(
                    group: $group,
                    conflictingHostnames: appState.conflictingHostnames,
                    onEdit: { editingGroup = group },
                    onDelete: {
                        if let idx = appState.groups.firstIndex(where: { $0.id == group.id }) {
                            appState.groups.remove(at: idx)
                            appState.save()
                            if selectedGroupID == group.id { selectedGroupID = nil }
                        }
                    }
                )
                .tag(group.id)
            }
            .onMove(perform: appState.moveGroup)
        }
        .navigationTitle("分组")
        .navigationSplitViewColumnWidth(min: 200, ideal: 220)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: { showAddGroup = true }) {
                    Image(systemName: "plus")
                }
                .help("添加新分组 (⌘N)")
                .keyboardShortcut("n", modifiers: .command)
            }
        }
        .sheet(isPresented: $showAddGroup) {
            EditGroupSheet(groupName: $newGroupName) {
                if !newGroupName.trimmingCharacters(in: .whitespaces).isEmpty {
                    appState.addGroup(name: newGroupName.trimmingCharacters(in: .whitespaces))
                    newGroupName = ""
                }
            }
        }
        .sheet(item: $editingGroup) { group in
            EditGroupSheetEditing(group: group) { newName in
                if let idx = appState.groups.firstIndex(where: { $0.id == group.id }) {
                    appState.groups[idx].name = newName
                    appState.save()
                }
            }
        }
    }
}

struct GroupRow: View {
    @Binding var group: HostGroup
    let conflictingHostnames: Set<String>
    let onEdit: () -> Void
    let onDelete: () -> Void
    @Environment(AppState.self) private var appState

    private static let palette: [Color] = [
        .blue, .purple, .pink, .orange, .green, .teal, .indigo, .cyan
    ]

    private var iconColor: Color {
        guard group.enabled else { return .secondary.opacity(0.5) }
        let idx = abs(group.name.hashValue) % Self.palette.count
        return Self.palette[idx]
    }

    var hasConflicts: Bool {
        guard group.enabled else { return false }
        return group.entries.contains {
            $0.enabled && conflictingHostnames.contains($0.hostname.lowercased())
        }
    }

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 7)
                    .fill(iconColor)
                    .frame(width: 32, height: 32)
                Image(systemName: "server.rack")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
            }
            .animation(.easeInOut(duration: 0.2), value: group.enabled)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 4) {
                    Text(group.name)
                        .fontWeight(group.enabled ? .semibold : .regular)
                        .foregroundStyle(group.enabled ? .primary : .secondary)
                    if hasConflicts {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 10))
                            .foregroundStyle(.orange)
                            .help("该分组中有域名与其他已启用分组冲突")
                    }
                }
                Text("\(group.entries.filter(\.enabled).count) / \(group.entries.count) 条")
                    .font(.caption2)
                    .foregroundStyle(.tertiary)
            }

            Spacer()

            Toggle("", isOn: $group.enabled)
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.mini)
                .onChange(of: group.enabled) { _, _ in appState.save() }
        }
        .padding(.vertical, 3)
        .contextMenu {
            Button("重命名") { onEdit() }
            Divider()
            Button("删除", role: .destructive) { onDelete() }
        }
    }
}
