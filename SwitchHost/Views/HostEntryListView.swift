import SwiftUI

struct HostEntryListView: View {
    @Environment(AppState.self) private var appState
    @Binding var group: HostGroup
    @State private var showBatchEdit = false
    @State private var editingEntry: HostEntry?
    @State private var searchText = ""
    @State private var selectedEntryIDs: Set<UUID> = []
    @State private var showCopied = false

    var body: some View {
        List(selection: $selectedEntryIDs) {
            if searchText.isEmpty {
                ForEach($group.entries) { $entry in
                    EntryRow(
                        entry: $entry,
                        groupEnabled: group.enabled,
                        conflictingHostnames: appState.conflictingHostnames,
                        onEdit: { editingEntry = entry }
                    )
                    .tag(entry.id)
                }
                .onDelete { offsets in
                    group.entries.remove(atOffsets: offsets)
                    appState.save()
                }
                .onMove { source, dest in
                    group.entries.move(fromOffsets: source, toOffset: dest)
                    appState.save()
                }
            } else {
                ForEach(Array(group.entries.enumerated()), id: \.element.id) { idx, entry in
                    if entry.ip.localizedCaseInsensitiveContains(searchText) ||
                       entry.hostname.localizedCaseInsensitiveContains(searchText) ||
                       entry.comment.localizedCaseInsensitiveContains(searchText) {
                        EntryRow(
                            entry: $group.entries[idx],
                            groupEnabled: group.enabled,
                            conflictingHostnames: appState.conflictingHostnames,
                            onEdit: { editingEntry = group.entries[idx] }
                        )
                        .tag(entry.id)
                    }
                }
            }
        }
        .searchable(text: $searchText, prompt: "搜索 IP 或域名")
        .navigationTitle(group.name)
        .toolbar {
            if !selectedEntryIDs.isEmpty {
                ToolbarItem(placement: .automatic) {
                    Button(action: copySelected) {
                        Label(
                            showCopied ? "已复制 \(selectedEntryIDs.count) 条" : "复制 \(selectedEntryIDs.count) 条",
                            systemImage: showCopied ? "checkmark.circle.fill" : "doc.on.clipboard"
                        )
                    }
                    .tint(showCopied ? .green : .accentColor)
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Button(action: { showBatchEdit = true }) {
                    Label("编辑 host", systemImage: "square.and.pencil")
                }
                .help("编辑 host (⌘E)")
                .keyboardShortcut("e", modifiers: .command)
            }
        }
        .sheet(item: $editingEntry) { entry in
            EditEntrySheetForExisting(groupID: group.id, entry: entry)
        }
        .sheet(isPresented: $showBatchEdit) {
            BatchEditSheet(groupID: group.id)
        }
    }

    private func copySelected() {
        let entries = group.entries.filter { selectedEntryIDs.contains($0.id) }
        guard !entries.isEmpty else { return }

        let maxIPWidth = entries.map { $0.ip.count }.max() ?? 0
        let text = entries.map { entry in
            let paddedIP = entry.ip.padding(toLength: maxIPWidth, withPad: " ", startingAt: 0)
            var line = "\(paddedIP)  \(entry.hostname)"
            if !entry.comment.isEmpty { line += "  # \(entry.comment)" }
            return line
        }.joined(separator: "\n")

        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)

        showCopied = true
        Task {
            try? await Task.sleep(for: .seconds(2))
            showCopied = false
        }
    }
}

struct EntryRow: View {
    @Binding var entry: HostEntry
    let groupEnabled: Bool
    let conflictingHostnames: Set<String>
    let onEdit: () -> Void
    @Environment(AppState.self) private var appState

    var effectivelyEnabled: Bool { groupEnabled && entry.enabled }

    var isConflicting: Bool {
        effectivelyEnabled && conflictingHostnames.contains(entry.hostname.lowercased())
    }

    var body: some View {
        HStack(spacing: 8) {
            Circle()
                .fill(effectivelyEnabled ? Color.green : Color.secondary.opacity(0.3))
                .frame(width: 7, height: 7)
                .animation(.easeInOut(duration: 0.2), value: effectivelyEnabled)

            Toggle("", isOn: $entry.enabled)
                .labelsHidden()
                .toggleStyle(.checkbox)
                .disabled(!groupEnabled)
                .onChange(of: entry.enabled) { _, _ in appState.save() }

            Image(systemName: "globe")
                .font(.system(size: 12))
                .foregroundStyle(effectivelyEnabled ? .blue : .secondary.opacity(0.5))
                .frame(width: 16)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(entry.ip)
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(effectivelyEnabled ? .primary : .secondary)

                    Image(systemName: "arrow.right")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.tertiary)

                    Text(entry.hostname)
                        .font(.system(.body, design: .monospaced))
                        .foregroundStyle(effectivelyEnabled ? .primary : .secondary)

                    if isConflicting {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(.orange)
                            .help("该域名在多个已启用分组中重复，后定义的会覆盖前面的")
                    }
                }
                if !entry.comment.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "text.bubble")
                            .font(.system(size: 9))
                            .foregroundStyle(.tertiary)
                        Text(entry.comment)
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                }
            }
            .onDoubleClick { onEdit() }

            Spacer()
        }
        .padding(.vertical, 3)
        .contentShape(Rectangle())
        .contextMenu {
            Button("编辑") { onEdit() }
        }
    }
}

struct EditEntrySheetForExisting: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    let groupID: UUID
    @State private var entry: HostEntry

    init(groupID: UUID, entry: HostEntry) {
        self.groupID = groupID
        self._entry = State(initialValue: entry)
    }

    var body: some View {
        EditEntrySheet(entry: $entry, title: "编辑 Host") {
            if let gIdx = appState.groups.firstIndex(where: { $0.id == groupID }),
               let eIdx = appState.groups[gIdx].entries.firstIndex(where: { $0.id == entry.id }) {
                appState.groups[gIdx].entries[eIdx] = entry
                appState.save()
            }
        }
    }
}
