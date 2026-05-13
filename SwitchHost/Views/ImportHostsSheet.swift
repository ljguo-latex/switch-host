import SwiftUI

struct ImportHostsSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss

    @State private var groupName = "从系统导入"
    @State private var entries: [HostEntry] = []

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("导入系统 hosts")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .center)

            if entries.isEmpty {
                ContentUnavailableView(
                    "没有可导入的条目",
                    systemImage: "doc.text",
                    description: Text("/etc/hosts 中不存在 SwitchHost 未托管的有效条目")
                )
                .frame(minHeight: 120)
            } else {
                Text("将以下 \(entries.count) 条未托管条目导入为新分组：")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                ScrollView {
                    VStack(alignment: .leading, spacing: 4) {
                        ForEach(entries) { entry in
                            HStack(spacing: 6) {
                                Text(entry.ip)
                                    .font(.system(.caption, design: .monospaced))
                                    .foregroundStyle(.secondary)
                                Image(systemName: "arrow.right")
                                    .font(.system(size: 9))
                                    .foregroundStyle(.tertiary)
                                Text(entry.hostname)
                                    .font(.system(.caption, design: .monospaced))
                                if !entry.comment.isEmpty {
                                    Text("# \(entry.comment)")
                                        .font(.caption)
                                        .foregroundStyle(.tertiary)
                                }
                            }
                        }
                    }
                    .padding(8)
                }
                .frame(maxHeight: 200)
                .background(Color.secondary.opacity(0.05))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.secondary.opacity(0.2)))

                HStack {
                    Text("分组名称：")
                        .font(.callout)
                    TextField("输入分组名称", text: $groupName)
                        .textFieldStyle(.roundedBorder)
                }
            }

            HStack {
                Spacer()
                Button("取消") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                if !entries.isEmpty {
                    Button("导入") { importEntries() }
                        .buttonStyle(.borderedProminent)
                        .keyboardShortcut(.defaultAction)
                        .disabled(groupName.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .padding(24)
        .frame(width: 480)
        .onAppear { loadEntries() }
    }

    private func loadEntries() {
        let content = (try? String(contentsOfFile: "/etc/hosts", encoding: .utf8)) ?? ""
        entries = HostsFileManager.parseUserEntries(from: content)
    }

    private func importEntries() {
        let name = groupName.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        let order = (appState.groups.map(\.sortOrder).max() ?? -1) + 1
        let group = HostGroup(name: name, entries: entries, sortOrder: order)
        appState.groups.append(group)
        appState.save()
        dismiss()
    }
}
