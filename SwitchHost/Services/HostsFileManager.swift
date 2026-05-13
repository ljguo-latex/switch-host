import Foundation

enum HostsFileManager {
    static let beginMarker = "# ====== SwitchHost BEGIN:"
    static let endMarker = "# ====== SwitchHost END:"

    // Parse /etc/hosts content into user segments and managed group names
    struct ParseResult {
        var userLines: [String]           // lines outside managed blocks (in order)
        var managedGroupNames: [String]   // order of existing managed blocks
        var managedBlocks: [String: [String]] // groupName -> lines inside block (excluding markers)
    }

    static func parse(content: String) -> ParseResult {
        var userLines: [String] = []
        var managedGroupNames: [String] = []
        var managedBlocks: [String: [String]] = [:]

        var currentGroup: String?
        var currentLines: [String] = []

        for line in content.components(separatedBy: .newlines) {
            if line.hasPrefix(beginMarker) {
                let name = groupName(from: line, marker: beginMarker)
                currentGroup = name
                currentLines = []
            } else if line.hasPrefix(endMarker) {
                if let group = currentGroup {
                    if !managedGroupNames.contains(group) {
                        managedGroupNames.append(group)
                    }
                    managedBlocks[group] = currentLines
                }
                currentGroup = nil
                currentLines = []
            } else if currentGroup != nil {
                currentLines.append(line)
            } else {
                userLines.append(line)
            }
        }

        // Remove trailing empty lines from userLines
        while userLines.last?.trimmingCharacters(in: .whitespaces).isEmpty == true {
            userLines.removeLast()
        }

        return ParseResult(userLines: userLines, managedGroupNames: managedGroupNames, managedBlocks: managedBlocks)
    }

    static func reconstruct(existingContent: String, groups: [HostGroup]) -> String {
        let parsed = parse(content: existingContent)

        var lines: [String] = parsed.userLines

        // Append managed blocks for all current groups
        for group in groups {
            lines.append("")
            lines.append("\(beginMarker) \(group.name) ======")
            lines.append(contentsOf: serialize(group: group))
            lines.append("\(endMarker) \(group.name) ======")
        }

        lines.append("")
        return lines.joined(separator: "\n")
    }

    static func serialize(group: HostGroup) -> [String] {
        let maxIPWidth = group.entries.map { $0.ip.count }.max() ?? 0
        return group.entries.map { entry in
            let paddedIP = entry.ip.padding(toLength: maxIPWidth, withPad: " ", startingAt: 0)
            let base = "\(paddedIP)  \(entry.hostname)"
            let withComment = entry.comment.isEmpty ? base : "\(base)  # \(entry.comment)"
            return (!group.enabled || !entry.enabled) ? "# \(withComment)" : withComment
        }
    }

    // Extract valid host entries from the non-managed (user) section of /etc/hosts
    static func parseUserEntries(from content: String) -> [HostEntry] {
        let parsed = parse(content: content)
        return parsed.userLines.compactMap { line -> HostEntry? in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty, !trimmed.hasPrefix("#") else { return nil }
            let commentSplit = trimmed.components(separatedBy: "#")
            let parts = commentSplit[0]
                .trimmingCharacters(in: .whitespaces)
                .components(separatedBy: .whitespaces)
                .filter { !$0.isEmpty }
            guard parts.count >= 2 else { return nil }
            let comment = commentSplit.dropFirst().joined(separator: "#")
                .trimmingCharacters(in: .whitespaces)
            return HostEntry(ip: parts[0], hostname: parts[1], comment: comment)
        }
    }

    private static func groupName(from line: String, marker: String) -> String {
        var name = line
        name.removeFirst(marker.count)
        name = name.trimmingCharacters(in: .whitespaces)
        if name.hasSuffix("======") {
            name.removeLast(6)
            name = name.trimmingCharacters(in: .whitespaces)
        }
        return name
    }
}
