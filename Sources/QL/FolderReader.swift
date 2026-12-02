import Foundation

enum FolderReader {
    static func read(url: URL) -> PreviewModel {
        let settings = PreviewSettings.load()
        let fm = FileManager.default
        let keys: [URLResourceKey] = [.isDirectoryKey, .fileSizeKey,
                                      .contentModificationDateKey, .nameKey,
                                      .isHiddenKey]

        var entries: [PreviewEntry] = []
        var aggregate: Int64 = 0
        var truncated = false
        var topLevelCount = 0
        var failure: String?

        // Grid mode shows one flat page of icons; only lists expand.
        let maxDepth = settings.previewAsGrid ? 1 : max(1, settings.folderDepth)

        func children(of dir: URL) -> [URL]? {
            guard let items = try? fm.contentsOfDirectory(
                at: dir, includingPropertiesForKeys: keys,
                options: [.skipsSubdirectoryDescendants]) else { return nil }
            let visible = settings.showHiddenFiles ? items : items.filter { url in
                // Finder hides dot-files and anything carrying the invisible flag,
                // which is how a folder's custom "Icon\r" resource stays out of sight.
                if url.lastPathComponent.hasPrefix(".") { return false }
                let hidden = (try? url.resourceValues(forKeys: [.isHiddenKey]).isHidden) ?? false
                return !hidden
            }
            return visible.sorted { a, b in
                let ad = (try? a.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
                let bd = (try? b.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) ?? false
                if ad != bd { return ad && !bd }
                return a.lastPathComponent.localizedCaseInsensitiveCompare(b.lastPathComponent) == .orderedAscending
            }
        }

        func walk(_ dir: URL, depth: Int) {
            guard entries.count < PreviewBuilder.maxRows else { truncated = true; return }
            guard let items = children(of: dir) else {
                if depth == 0 { failure = "Can't read this folder's contents." }
                return
            }
            if depth == 0 { topLevelCount = items.count }

            for item in items {
                guard entries.count < PreviewBuilder.maxRows else { truncated = true; return }
                let vals = try? item.resourceValues(forKeys: Set(keys))
                let isDir = vals?.isDirectory ?? false
                let size = Int64(vals?.fileSize ?? 0)
                if !isDir { aggregate += size }

                var childCount = -1
                if isDir { childCount = children(of: item)?.count ?? -1 }

                entries.append(PreviewEntry(
                    name: item.lastPathComponent,
                    isDirectory: isDir,
                    size: isDir ? -1 : size,
                    modified: vals?.contentModificationDate,
                    childCount: childCount,
                    path: item.path,
                    depth: depth))

                if isDir, depth + 1 < maxDepth { walk(item, depth: depth + 1) }
            }
        }

        walk(url, depth: 0)

        let note = failure ?? (topLevelCount == 0 ? "This folder is empty." : nil)
        return PreviewModel(kind: .folder, title: url.lastPathComponent,
                            sourcePath: url.path,
                            entries: entries, totalCount: topLevelCount,
                            totalSize: aggregate, truncated: truncated, note: note)
    }
}
