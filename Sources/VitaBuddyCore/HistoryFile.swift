import Foundation

/// Keeps the history in a text file with one visit per line. Adding a visit
/// only writes at the end, so nothing already saved can be damaged by it.
public struct HistoryFile: Sendable {
    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    /// Lines that cannot be read, for example from a newer version, are left
    /// out here but stay in the file.
    public func load() throws -> History {
        let visits = try lines().compactMap(Self.visit)
        // The clock may have been set back between two visits.
        return History(visits.sorted { $0.date < $1.date })
    }

    public func add(_ visit: Visit) throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        if !FileManager.default.fileExists(atPath: url.path) { try Data().write(to: url) }
        let file = try FileHandle(forUpdating: url)
        defer { try? file.close() }
        var line = try JSONEncoder().encode(visit) + Data("\n".utf8)
        let end = try file.seekToEnd()
        if end > 0 {
            // A line cut short, by a power cut say, must not swallow this one.
            try file.seek(toOffset: end - 1)
            if try file.read(upToCount: 1) != Data("\n".utf8) { line = Data("\n".utf8) + line }
        }
        try file.write(contentsOf: line)
    }

    /// Deletes one reminder's visits, or everything.
    public func delete(_ reminder: UUID?) throws {
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        guard let reminder else { return try FileManager.default.removeItem(at: url) }
        let kept = try lines().filter { Self.visit($0)?.reminder != reminder }
        try Data(kept.map { $0 + Data("\n".utf8) }.joined()).write(to: url, options: .atomic)
    }

    private func lines() throws -> [Data] {
        guard FileManager.default.fileExists(atPath: url.path) else { return [] }
        return try Data(contentsOf: url).split(separator: UInt8(ascii: "\n")).map { Data($0) }
    }

    private static func visit(_ line: Data) -> Visit? {
        try? JSONDecoder().decode(Visit.self, from: line)
    }
}
