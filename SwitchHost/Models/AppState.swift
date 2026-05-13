import Foundation
import Observation
import Network

@MainActor
@Observable
final class AppState {
    var groups: [HostGroup] = []
    var isApplying: Bool = false
    var applyError: String?
    var applySuccess: Bool = false
    var helperInstalled: Bool = false
    var showHelperInstallSheet: Bool = false

    var autoApply: Bool = (UserDefaults.standard.object(forKey: "autoApply") as? Bool) ?? true {
        didSet { UserDefaults.standard.set(autoApply, forKey: "autoApply") }
    }

    // Weak-ish reference for auto-apply trigger
    var helperClient: PrivilegedHelperClient?

    // Undo
    private var undoStack: [[HostGroup]] = []
    private var isUndoing = false
    var canUndo: Bool { !undoStack.isEmpty }

    private let dataStore = DataStore()
    private(set) var appliedGroups: [HostGroup] = []

    var hasUnappliedChanges: Bool {
        let encoder = JSONEncoder()
        let current = (try? encoder.encode(groups)) ?? Data()
        let applied = (try? encoder.encode(appliedGroups)) ?? Data()
        return current != applied
    }

    // Only flag hostnames where the same (hostname, IP family) appears in multiple different groups.
    // IPv4 + IPv6 entries for the same hostname are complementary, not conflicting.
    var conflictingHostnames: Set<String> {
        struct Key: Hashable { let hostname: String; let isIPv6: Bool }
        var groupsPerKey: [Key: Set<UUID>] = [:]
        for group in groups where group.enabled {
            for entry in group.entries where entry.enabled {
                let key = Key(
                    hostname: entry.hostname.lowercased(),
                    isIPv6: IPv6Address(entry.ip) != nil
                )
                groupsPerKey[key, default: []].insert(group.id)
            }
        }
        return Set(groupsPerKey.filter { $0.value.count > 1 }.map(\.key.hostname))
    }

    func load() {
        groups = (try? dataStore.load()) ?? []
        appliedGroups = groups
    }

    func save() {
        if !isUndoing {
            undoStack.append(groups)
            if undoStack.count > 30 { undoStack.removeFirst() }
        }
        persistData()
        triggerAutoApplyIfNeeded()
    }

    func undo() {
        guard let prev = undoStack.popLast() else { return }
        isUndoing = true
        groups = prev
        persistData()
        isUndoing = false
        triggerAutoApplyIfNeeded()
    }

    func addGroup(name: String) {
        let order = (groups.map(\.sortOrder).max() ?? -1) + 1
        groups.append(HostGroup(name: name, sortOrder: order))
        save()
    }

    func deleteGroup(at offsets: IndexSet) {
        groups.remove(atOffsets: offsets)
        save()
    }

    func moveGroup(from source: IndexSet, to destination: Int) {
        groups.move(fromOffsets: source, toOffset: destination)
        for (i, _) in groups.enumerated() { groups[i].sortOrder = i }
        save()
    }

    func applyChanges(using client: PrivilegedHelperClient) async {
        guard client.isSetupComplete else {
            showHelperInstallSheet = true
            return
        }

        isApplying = true
        applyError = nil
        applySuccess = false

        do {
            let currentContent = (try? String(contentsOfFile: "/etc/hosts", encoding: .utf8)) ?? ""
            let newContent = HostsFileManager.reconstruct(existingContent: currentContent, groups: groups)

            try await backupCurrentHosts()
            try await client.writeHostsFile(content: newContent)

            persistData()
            appliedGroups = groups
            applySuccess = true
            Task {
                try? await Task.sleep(for: .seconds(2))
                applySuccess = false
            }
        } catch {
            applyError = error.localizedDescription
        }

        isApplying = false
    }

    private func persistData() {
        try? dataStore.save(groups)
    }

    private func triggerAutoApplyIfNeeded() {
        guard autoApply, let client = helperClient, !isApplying else { return }
        Task { await applyChanges(using: client) }
    }

    private func backupCurrentHosts() async throws {
        let fm = FileManager.default
        let support = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let backupDir = support.appendingPathComponent("SwitchHost/backups")
        try fm.createDirectory(at: backupDir, withIntermediateDirectories: true)

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        let name = "hosts.\(formatter.string(from: Date()))"
        let dest = backupDir.appendingPathComponent(name)

        if let data = try? Data(contentsOf: URL(fileURLWithPath: "/etc/hosts")) {
            try data.write(to: dest)
        }
    }
}
