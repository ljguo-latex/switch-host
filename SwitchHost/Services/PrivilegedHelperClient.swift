import Foundation

enum HelperError: LocalizedError {
    case writeError(String)
    case permissionDenied

    var errorDescription: String? {
        switch self {
        case .writeError(let msg): return "写入失败: \(msg)"
        case .permissionDenied: return "权限被拒绝"
        }
    }
}

@MainActor
final class PrivilegedHelperClient: ObservableObject {
    static let helperPath = "/usr/local/bin/switchhost-write"
    static let sudoersPath = "/etc/sudoers.d/switchhost"

    private static let helperScript = """
    #!/bin/bash
    TMP=$(mktemp /tmp/switchhost.XXXXXX)
    cat > "$TMP"
    chmod 644 "$TMP"
    /bin/mv "$TMP" /etc/hosts
    /usr/bin/dscacheutil -flushcache
    /bin/kill -HUP $(pgrep mDNSResponder) 2>/dev/null || true
    """

    var isSetupComplete: Bool {
        FileManager.default.fileExists(atPath: Self.helperPath) &&
        FileManager.default.fileExists(atPath: Self.sudoersPath)
    }

    func setupPrivileges() async throws {
        let username = NSUserName()
        let rule = "\(username) ALL=(ALL) NOPASSWD: \(Self.helperPath)"
        let tmpPath = "/tmp/switchhost-helper-install.sh"

        try Self.helperScript.write(toFile: tmpPath, atomically: true, encoding: .utf8)

        let cmd = "cp '\(tmpPath)' '\(Self.helperPath)' && chmod 755 '\(Self.helperPath)' && chown root:wheel '\(Self.helperPath)' && echo '\(rule)' > '\(Self.sudoersPath)' && chmod 440 '\(Self.sudoersPath)' && chown root:wheel '\(Self.sudoersPath)' && rm -f '\(tmpPath)'"
        let escaped = cmd.replacingOccurrences(of: "\"", with: "\\\"")
        let appleScript = "do shell script \"\(escaped)\" with administrator privileges"

        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            DispatchQueue.global(qos: .userInitiated).async {
                var error: NSDictionary?
                NSAppleScript(source: appleScript)?.executeAndReturnError(&error)
                if let err = error {
                    let msg = err[NSAppleScript.errorMessage] as? String ?? "未知错误"
                    if let code = err[NSAppleScript.errorNumber] as? Int, code == -128 {
                        cont.resume(throwing: HelperError.permissionDenied)
                    } else {
                        cont.resume(throwing: HelperError.writeError(msg))
                    }
                } else {
                    cont.resume()
                }
            }
        }
    }

    func writeHostsFile(content: String) async throws {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/sudo")
        task.arguments = ["-n", Self.helperPath]

        let inputPipe = Pipe()
        let errorPipe = Pipe()
        task.standardInput = inputPipe
        task.standardError = errorPipe

        try task.run()
        if let data = content.data(using: .utf8) {
            inputPipe.fileHandleForWriting.write(data)
        }
        inputPipe.fileHandleForWriting.closeFile()
        task.waitUntilExit()

        guard task.terminationStatus == 0 else {
            let errMsg = String(data: errorPipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8)?
                .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            throw HelperError.writeError(errMsg.isEmpty ? "退出码 \(task.terminationStatus)" : errMsg)
        }
    }
}
