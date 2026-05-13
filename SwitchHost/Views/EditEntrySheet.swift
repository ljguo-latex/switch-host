import SwiftUI
import Network

struct EditEntrySheet: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var entry: HostEntry
    let title: String
    let onSave: () -> Void

    @State private var ipError: String?
    @State private var hostnameError: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title)
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .center)

            Grid(alignment: .leading, verticalSpacing: 12) {
                GridRow {
                    Text("IP 地址").gridColumnAlignment(.trailing)
                    VStack(alignment: .leading, spacing: 4) {
                        TextField("如：127.0.0.1", text: $entry.ip)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 240)
                            .onChange(of: entry.ip) { _, _ in ipError = nil }
                        if let err = ipError {
                            Text(err).font(.caption).foregroundStyle(.red)
                        }
                    }
                }
                GridRow {
                    Text("主机名").gridColumnAlignment(.trailing)
                    VStack(alignment: .leading, spacing: 4) {
                        TextField("如：api.dev.example.com", text: $entry.hostname)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 240)
                            .onChange(of: entry.hostname) { _, _ in hostnameError = nil }
                        if let err = hostnameError {
                            Text(err).font(.caption).foregroundStyle(.red)
                        }
                    }
                }
                GridRow {
                    Text("注释（可选）").gridColumnAlignment(.trailing)
                    TextField("备注信息", text: $entry.comment)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 240)
                }
                GridRow {
                    Text("启用").gridColumnAlignment(.trailing)
                    Toggle("", isOn: $entry.enabled).labelsHidden()
                }
            }

            HStack {
                Spacer()
                Button("取消") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Button("保存") { save() }
                    .keyboardShortcut(.defaultAction)
                    .buttonStyle(.borderedProminent)
                    .disabled(entry.ip.isEmpty || entry.hostname.isEmpty)
            }
        }
        .padding(24)
        .frame(width: 380)
    }

    private func save() {
        var valid = true

        let trimmedIP = entry.ip.trimmingCharacters(in: .whitespaces)
        if IPv4Address(trimmedIP) == nil && IPv6Address(trimmedIP) == nil {
            ipError = "请输入有效的 IPv4 或 IPv6 地址"
            valid = false
        }

        let trimmedHost = entry.hostname.trimmingCharacters(in: .whitespaces)
        if trimmedHost.isEmpty {
            hostnameError = "主机名不能为空"
            valid = false
        }

        if valid {
            entry.ip = trimmedIP
            entry.hostname = trimmedHost
            onSave()
            dismiss()
        }
    }
}
