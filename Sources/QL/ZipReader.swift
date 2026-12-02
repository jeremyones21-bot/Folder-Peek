import Foundation

/// Minimal, dependency-free ZIP central-directory reader.
/// Lists entries and their sizes WITHOUT extracting/inflating any file data.
enum ZipReader {

    private final class Node {
        let name: String
        var isDir: Bool
        var size: Int64 = -1
        var modified: Date?
        var children: [String: Node] = [:]
        var order: [String] = []
        init(name: String, isDir: Bool) { self.name = name; self.isDir = isDir }

        func child(_ n: String, isDir: Bool) -> Node {
            if let existing = children[n] {
                if isDir { existing.isDir = true }
                return existing
            }
            let node = Node(name: n, isDir: isDir)
            children[n] = node
            order.append(n)
            return node
        }
        var sortedChildren: [Node] {
            order.compactMap { children[$0] }.sorted { a, b in
                if a.isDir != b.isDir { return a.isDir && !b.isDir }
                return a.name.localizedCaseInsensitiveCompare(b.name) == .orderedAscending
            }
        }
    }

    static func read(url: URL) throws -> PreviewModel {
        let settings = PreviewSettings.load()
        let data = try Data(contentsOf: url, options: .mappedIfSafe)
        guard let eocd = findEOCD(in: data) else {
            return PreviewModel(kind: .zip, title: url.lastPathComponent,
                                sourcePath: url.path,
                                entries: [], totalCount: 0, totalSize: -1,
                                truncated: false,
                                note: "Not a readable zip archive (no central directory).")
        }

        var offset = Int(eocd.cdOffset)
        let end = data.count
        var scanned = 0
        var aggregate: Int64 = 0
        let root = Node(name: "", isDir: true)

        while offset + 46 <= end && scanned < eocd.entryCount {
            guard readU32(data, offset) == 0x0201_4b50 else { break }
            let dosTime = readU16(data, offset + 12)
            let dosDate = readU16(data, offset + 14)
            let uncompressed = readU32(data, offset + 24)
            let nameLen = Int(readU16(data, offset + 28))
            let extraLen = Int(readU16(data, offset + 30))
            let commentLen = Int(readU16(data, offset + 32))
            let nameStart = offset + 46
            guard nameStart + nameLen <= end else { break }
            let nameData = data.subdata(in: nameStart ..< nameStart + nameLen)
            let rawName = String(data: nameData, encoding: .utf8)
                ?? String(decoding: nameData, as: UTF8.self)
            offset = nameStart + nameLen + extraLen + commentLen
            scanned += 1

            let isDirEntry = rawName.hasSuffix("/")
            let trimmed = isDirEntry ? String(rawName.dropLast()) : rawName
            let comps = trimmed.split(separator: "/", omittingEmptySubsequences: true).map(String.init)
            guard !comps.isEmpty else { continue }
            // Skip macOS resource-fork noise, and hidden files unless asked for.
            if comps.first == "__MACOSX" { continue }
            if !settings.showHiddenFiles, comps.contains(where: { $0.hasPrefix(".") }) { continue }

            if !isDirEntry { aggregate += Int64(uncompressed) }

            var cursor = root
            for (i, comp) in comps.enumerated() {
                let last = (i == comps.count - 1)
                let dir = !last || isDirEntry
                let node = cursor.child(comp, isDir: dir)
                if last && !dir {
                    node.size = Int64(uncompressed)
                    node.modified = dosDate == 0 ? nil : dosDateTime(date: dosDate, time: dosTime)
                }
                cursor = node
            }
        }

        // Flatten the tree depth-first, honouring the configured depth.
        let maxDepth = settings.previewAsGrid ? 1 : max(1, settings.folderDepth)
        var entries: [PreviewEntry] = []
        var truncated = false

        func flatten(_ node: Node, depth: Int) {
            for child in node.sortedChildren {
                guard entries.count < PreviewBuilder.maxRows else { truncated = true; return }
                entries.append(PreviewEntry(
                    name: child.name,
                    isDirectory: child.isDir,
                    size: child.isDir ? -1 : child.size,
                    modified: child.modified,
                    childCount: child.isDir ? child.children.count : -1,
                    path: nil,
                    depth: depth))
                if child.isDir, depth + 1 < maxDepth { flatten(child, depth: depth + 1) }
            }
        }
        flatten(root, depth: 0)

        let note = root.children.isEmpty ? "This archive is empty." : nil
        return PreviewModel(kind: .zip, title: url.lastPathComponent,
                            sourcePath: url.path,
                            entries: entries, totalCount: root.children.count,
                            totalSize: aggregate, truncated: truncated, note: note)
    }

    // MARK: - Binary helpers

    private static func readU16(_ d: Data, _ o: Int) -> UInt16 {
        UInt16(d[d.startIndex + o]) | (UInt16(d[d.startIndex + o + 1]) << 8)
    }

    private static func readU32(_ d: Data, _ o: Int) -> UInt32 {
        UInt32(d[d.startIndex + o]) | (UInt32(d[d.startIndex + o + 1]) << 8)
            | (UInt32(d[d.startIndex + o + 2]) << 16) | (UInt32(d[d.startIndex + o + 3]) << 24)
    }

    private struct EOCD { let entryCount: Int; let cdOffset: UInt32 }

    /// Scan backwards for End Of Central Directory record (sig 0x06054b50).
    private static func findEOCD(in data: Data) -> EOCD? {
        let sig: UInt32 = 0x0605_4b50
        let n = data.count
        guard n >= 22 else { return nil }
        let minStart = max(0, n - 22 - 65535)
        var i = n - 22
        while i >= minStart {
            if readU32(data, i) == sig {
                return EOCD(entryCount: Int(readU16(data, i + 10)), cdOffset: readU32(data, i + 16))
            }
            i -= 1
        }
        return nil
    }

    /// Convert DOS date/time fields to a Date.
    private static func dosDateTime(date: UInt16, time: UInt16) -> Date? {
        var c = DateComponents()
        c.year = Int((date >> 9) & 0x7F) + 1980
        c.month = Int((date >> 5) & 0x0F)
        c.day = Int(date & 0x1F)
        c.hour = Int((time >> 11) & 0x1F)
        c.minute = Int((time >> 5) & 0x3F)
        c.second = Int(time & 0x1F) * 2
        return Calendar(identifier: .gregorian).date(from: c)
    }
}
