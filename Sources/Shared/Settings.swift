import Foundation
import Combine

/// Preference keys shared between the host app and the Quick Look extension.
enum PrefKey {
    static let suite            = "com.jeremyjones.FolderPeek.settings"
    static let previewAsGrid    = "previewAsGrid"
    static let showHiddenFiles  = "showHiddenFiles"
    static let showExtensions   = "showFileExtensions"
    static let folderDepth      = "displayedFolderDepth"
    static let showSummary      = "showSummary"
    static let showPathBar      = "showPathBar"
    static let iconSize         = "iconSize"          // 0 small, 1 regular, 2 large
    static let showThumbnails   = "showThumbnails"
}

/// Immutable snapshot read by the preview extension on each render.
struct PreviewSettings {
    var previewAsGrid   = false
    var showHiddenFiles = false
    var showExtensions  = true
    var folderDepth     = 4
    var showSummary     = true
    var showPathBar     = true
    var iconSize        = 1
    var showThumbnails  = true

    var iconPoints: CGFloat { [16, 22, 32][max(0, min(2, iconSize))] }
    var rowHeight: CGFloat  { [26, 36, 48][max(0, min(2, iconSize))] }

    static func load() -> PreviewSettings {
        guard let d = UserDefaults(suiteName: PrefKey.suite) else { return PreviewSettings() }
        var s = PreviewSettings()
        if d.object(forKey: PrefKey.previewAsGrid)   != nil { s.previewAsGrid   = d.bool(forKey: PrefKey.previewAsGrid) }
        if d.object(forKey: PrefKey.showHiddenFiles) != nil { s.showHiddenFiles = d.bool(forKey: PrefKey.showHiddenFiles) }
        if d.object(forKey: PrefKey.showExtensions)  != nil { s.showExtensions  = d.bool(forKey: PrefKey.showExtensions) }
        if d.object(forKey: PrefKey.folderDepth)     != nil { s.folderDepth     = max(1, d.integer(forKey: PrefKey.folderDepth)) }
        if d.object(forKey: PrefKey.showSummary)     != nil { s.showSummary     = d.bool(forKey: PrefKey.showSummary) }
        if d.object(forKey: PrefKey.showPathBar)     != nil { s.showPathBar     = d.bool(forKey: PrefKey.showPathBar) }
        if d.object(forKey: PrefKey.iconSize)        != nil { s.iconSize        = d.integer(forKey: PrefKey.iconSize) }
        if d.object(forKey: PrefKey.showThumbnails)  != nil { s.showThumbnails  = d.bool(forKey: PrefKey.showThumbnails) }
        return s
    }
}

/// Observable settings object backing the app's UI; writes straight through to
/// the shared defaults domain the extension reads.
final class AppSettings: ObservableObject {
    static let shared = AppSettings()
    private let d = UserDefaults(suiteName: PrefKey.suite) ?? .standard

    @Published var previewAsGrid: Bool   { didSet { d.set(previewAsGrid,   forKey: PrefKey.previewAsGrid) } }
    @Published var showHiddenFiles: Bool { didSet { d.set(showHiddenFiles, forKey: PrefKey.showHiddenFiles) } }
    @Published var showExtensions: Bool  { didSet { d.set(showExtensions,  forKey: PrefKey.showExtensions) } }
    @Published var folderDepth: Int      { didSet { d.set(folderDepth,     forKey: PrefKey.folderDepth) } }
    @Published var showSummary: Bool     { didSet { d.set(showSummary,     forKey: PrefKey.showSummary) } }
    @Published var showPathBar: Bool     { didSet { d.set(showPathBar,     forKey: PrefKey.showPathBar) } }
    @Published var iconSize: Int         { didSet { d.set(iconSize,        forKey: PrefKey.iconSize) } }
    @Published var showThumbnails: Bool  { didSet { d.set(showThumbnails,  forKey: PrefKey.showThumbnails) } }

    private init() {
        let s = PreviewSettings.load()
        previewAsGrid   = s.previewAsGrid
        showHiddenFiles = s.showHiddenFiles
        showExtensions  = s.showExtensions
        folderDepth     = s.folderDepth
        showSummary     = s.showSummary
        showPathBar     = s.showPathBar
        iconSize        = s.iconSize
        showThumbnails  = s.showThumbnails
    }
}
