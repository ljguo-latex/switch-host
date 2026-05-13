import Foundation

struct HostEntry: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var ip: String
    var hostname: String
    var comment: String
    var enabled: Bool

    init(id: UUID = UUID(), ip: String, hostname: String, comment: String = "", enabled: Bool = true) {
        self.id = id
        self.ip = ip
        self.hostname = hostname
        self.comment = comment
        self.enabled = enabled
    }
}

struct HostGroup: Identifiable, Codable {
    var id: UUID = UUID()
    var name: String
    var enabled: Bool
    var entries: [HostEntry]
    var sortOrder: Int

    init(id: UUID = UUID(), name: String, enabled: Bool = true, entries: [HostEntry] = [], sortOrder: Int = 0) {
        self.id = id
        self.name = name
        self.enabled = enabled
        self.entries = entries
        self.sortOrder = sortOrder
    }
}

struct AppData: Codable {
    var version: Int = 1
    var groups: [HostGroup]
}
