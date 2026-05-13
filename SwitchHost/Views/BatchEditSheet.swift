import SwiftUI
import Network

struct BatchEditSheet: View {
    @Environment(AppState.self) private var appState
    @Environment(\.dismiss) private var dismiss
    let groupID: UUID

    @State private var text: String
    @State private var parsedEntries: [HostEntry] = []

    init(groupID: UUID) {
        self.groupID = groupID
        self._text = State(initialValue: "")
    }

    var invalidIPCount: Int {
        parsedEntries.filter { entry in
            IPv4Address(entry.ip) == nil && IPv6Address(entry.ip) == nil
        }.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("编辑 host")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .center)

            Text("直接编辑下方文本，每行一条。以 # 开头的有效行将被保存为禁用状态。保存后将替换当前组的所有条目。")
                .font(.caption)
                .foregroundStyle(.secondary)

            TextEditor(text: $text)
                .font(.system(.body, design: .monospaced))
                .frame(minHeight: 240)
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(Color.secondary.opacity(0.3), lineWidth: 1)
                )
                .onChange(of: text) { _, _ in
                    parsedEntries = parseLines(text)
                }

            HStack {
                Text("共 \(parsedEntries.count) 条")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if invalidIPCount > 0 {
                    Label("\(invalidIPCount) 条 IP 格式无效", systemImage: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
                Spacer()
                Button("取消") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("保存修改") { save() }
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
                    .disabled(invalidIPCount > 0 && !parsedEntries.isEmpty)
            }
        }
        .padding(24)
        .frame(width: 520)
        .onAppear { loadCurrentEntries() }
    }

    private func loadCurrentEntries() {
        guard let group = appState.groups.first(where: { $0.id == groupID }) else { return }
        text = formatEntries(group.entries)
        parsedEntries = group.entries
    }

    private func formatEntries(_ entries: [HostEntry]) -> String {
        guard !entries.isEmpty else { return "" }
        let maxIPWidth = entries.map { $0.ip.count }.max() ?? 0
        return entries.map { entry in
            let paddedIP = entry.ip.padding(toLength: maxIPWidth, withPad: " ", startingAt: 0)
            var line = "\(paddedIP)  \(entry.hostname)"
            if !entry.comment.isEmpty { line += "  # \(entry.comment)" }
            return entry.enabled ? line : "# \(line)"
        }.joined(separator: "\n")
    }

    private func parseLines(_ input: String) -> [HostEntry] {
        var entries: [HostEntry] = []
        for rawLine in input.components(separatedBy: .newlines) {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.isEmpty { continue }

            let isDisabled = line.hasPrefix("#")
            let activeLine = isDisabled
                ? String(line.dropFirst()).trimmingCharacters(in: .whitespaces)
                : line

            let commentSplit = activeLine.components(separatedBy: "#")
            let parts = commentSplit[0]
                .trimmingCharacters(in: .whitespaces)
                .components(separatedBy: .whitespaces)
                .filter { !$0.isEmpty }
            let comment = commentSplit.dropFirst().joined(separator: "#")
                .trimmingCharacters(in: .whitespaces)

            guard parts.count >= 2 else { continue }
            entries.append(HostEntry(ip: parts[0], hostname: parts[1], comment: comment, enabled: !isDisabled))
        }
        return entries
    }

    private func save() {
        guard let idx = appState.groups.firstIndex(where: { $0.id == groupID }) else { return }
        appState.groups[idx].entries = parsedEntries
        appState.save()
        dismiss()
    }
}
