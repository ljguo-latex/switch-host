import SwiftUI

struct HelperInstallSheet: View {
    @Environment(AppState.self) private var appState
    @EnvironmentObject private var helperClient: PrivilegedHelperClient
    @Environment(\.dismiss) private var dismiss
    @State private var installing = false
    @State private var error: String?

    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "lock.shield.fill")
                .font(.system(size: 48))
                .foregroundStyle(.blue)

            Text("一次性授权")
                .font(.title2.bold())

            VStack(alignment: .leading, spacing: 8) {
                Label("安装 `/usr/local/bin/switchhost-write`", systemImage: "doc.badge.plus")
                Label("创建 `/etc/sudoers.d/switchhost` 免密规则", systemImage: "key.fill")
            }
            .font(.callout)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 8)

            Text("只需输入一次密码，之后切换 hosts 将静默完成，不再弹出授权框。")
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .frame(maxWidth: 320)

            if let err = error {
                Text(err)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 8)
            }

            HStack(spacing: 12) {
                Button("取消") { dismiss() }
                    .keyboardShortcut(.cancelAction)

                Button(action: install) {
                    if installing {
                        ProgressView().controlSize(.small)
                    } else {
                        Text("授权并安装")
                    }
                }
                .buttonStyle(.borderedProminent)
                .disabled(installing)
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(32)
        .frame(width: 400)
    }

    private func install() {
        installing = true
        error = nil
        let client = helperClient
        Task { @MainActor in
            do {
                try await client.setupPrivileges()
                appState.showHelperInstallSheet = false
                dismiss()
                await appState.applyChanges(using: client)
            } catch {
                self.error = error.localizedDescription
                self.installing = false
            }
        }
    }
}
