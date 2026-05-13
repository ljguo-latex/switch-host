import Foundation

final class DataStore {
    private let fileURL: URL

    init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = support.appendingPathComponent("SwitchHost")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        fileURL = dir.appendingPathComponent("groups.json")
    }

    func load() throws -> [HostGroup] {
        guard FileManager.default.fileExists(atPath: fileURL.path) else { return [] }
        let data = try Data(contentsOf: fileURL)
        let appData = try JSONDecoder().decode(AppData.self, from: data)
        return appData.groups.sorted { $0.sortOrder < $1.sortOrder }
    }

    func save(_ groups: [HostGroup]) throws {
        let appData = AppData(groups: groups)
        let data = try JSONEncoder().encode(appData)
        try data.write(to: fileURL, options: .atomic)
    }
}
