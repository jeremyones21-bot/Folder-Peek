import Foundation

/// A single row shown in a preview (one file/folder inside the previewed item).
struct PreviewEntry: Identifiable {
    let id = UUID()
    let name: String
    let isDirectory: Bool
    let size: Int64          // uncompressed size in bytes; -1 if unknown/na
    let modified: Date?      // nil if unknown
    let childCount: Int      // for directories, number of direct children; -1 if unknown
    let path: String?        // on-disk path (folders); nil for zip entries
    let depth: Int           // 0 = top level, deeper rows are indented
}

/// The full model backing one preview.
struct PreviewModel {
    enum Kind { case folder, zip }
    let kind: Kind
    let title: String        // display name of the previewed item
    let sourcePath: String   // path of the previewed folder/zip itself
    let entries: [PreviewEntry]
    let totalCount: Int      // top-level item count
    let totalSize: Int64     // aggregate uncompressed size, -1 if unknown
    let truncated: Bool
    let note: String?        // optional message (errors, truncation, empty)
}

enum PreviewBuilder {
    /// Cap on rows we render so the extension stays within its time/memory budget.
    static let maxRows = 1000

    static func build(from url: URL) throws -> PreviewModel {
        let fm = FileManager.default
        var isDir: ObjCBool = false
        let exists = fm.fileExists(atPath: url.path, isDirectory: &isDir)
        guard exists else {
            return PreviewModel(kind: .folder, title: url.lastPathComponent,
                                sourcePath: url.path,
                                entries: [], totalCount: 0, totalSize: -1,
                                truncated: false, note: "Item not found.")
        }

        if isDir.boolValue {
            return FolderReader.read(url: url)
        }
        return try ZipReader.read(url: url)
    }
}
