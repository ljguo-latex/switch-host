import Foundation

final class HostsWriter: NSObject, HelperProtocol {
    func writeHostsFile(content: String, withReply reply: @escaping (Error?) -> Void) {
        do {
            let tmpURL = URL(fileURLWithPath: "/tmp/hosts.switchhost.tmp")
            try content.write(to: tmpURL, atomically: false, encoding: .utf8)

            // Set correct permissions (644)
            try FileManager.default.setAttributes(
                [.posixPermissions: 0o644],
                ofItemAtPath: tmpURL.path
            )

            // Atomic rename to /etc/hosts
            guard rename(tmpURL.path, "/etc/hosts") == 0 else {
                throw NSError(
                    domain: NSPOSIXErrorDomain,
                    code: Int(errno),
                    userInfo: [NSLocalizedDescriptionKey: String(cString: strerror(errno))]
                )
            }
            reply(nil)
        } catch {
            reply(error)
        }
    }

    func flushDNSCache(withReply reply: @escaping (Error?) -> Void) {
        let task1 = Process()
        task1.launchPath = "/usr/bin/dscacheutil"
        task1.arguments = ["-flushcache"]
        try? task1.run()
        task1.waitUntilExit()

        let task2 = Process()
        task2.launchPath = "/bin/kill"
        task2.arguments = ["-HUP", mDNSResponderPID() ?? "0"]
        try? task2.run()
        task2.waitUntilExit()

        reply(nil)
    }

    func getVersion(withReply reply: @escaping (String) -> Void) {
        reply("1.0.0")
    }

    private func mDNSResponderPID() -> String? {
        let task = Process()
        task.launchPath = "/bin/ps"
        task.arguments = ["-ax", "-o", "pid,comm"]
        let pipe = Pipe()
        task.standardOutput = pipe
        try? task.run()
        task.waitUntilExit()

        let output = String(data: pipe.fileHandleForReading.readDataToEndOfFile(), encoding: .utf8) ?? ""
        for line in output.components(separatedBy: .newlines) {
            if line.contains("mDNSResponder") && !line.contains("Helper") {
                return line.trimmingCharacters(in: .whitespaces).components(separatedBy: .whitespaces).first
            }
        }
        return nil
    }
}
