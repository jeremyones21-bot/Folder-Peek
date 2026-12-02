import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct ContentListView: View {
    let model: PreviewModel
    let settings: PreviewSettings

    init(model: PreviewModel, settings: PreviewSettings = PreviewSettings.load()) {
        self.model = model
        self.settings = settings
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if settings.showSummary {
                header
                Divider()
            }

            if let note = model.note, model.entries.isEmpty {
                Spacer()
                Text(note)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                Spacer()
            } else if settings.previewAsGrid {
                gridBody
            } else {
                listBody
            }

            if settings.showPathBar {
                Divider()
                pathBar
            }
        }
        .background(Color(nsColor: .textBackgroundColor))
        .frame(minWidth: 520, minHeight: 400)
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: 12) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: model.sourcePath))
                .resizable()
                .interpolation(.high)
                .frame(width: 48, height: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(model.title)
                    .font(.title3.weight(.semibold))
                    .lineLimit(1)
                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    private var subtitle: String {
        var parts = ["\(model.totalCount) item\(model.totalCount == 1 ? "" : "s")"]
        if model.totalSize > 0 {
            parts.append(ByteCountFormatter.string(fromByteCount: model.totalSize, countStyle: .file))
        }
        return parts.joined(separator: " · ")
    }

    // MARK: List

    private var listBody: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(model.entries) { entry in
                    EntryRow(entry: entry, settings: settings, archive: model.kind == .zip)
                    Divider().padding(.leading, 16)
                }
                if model.truncated {
                    Text("Showing first \(model.entries.count) of many items")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(8)
                }
            }
        }
    }

    // MARK: Grid

    private var gridBody: some View {
        // Uniform cells: every icon sits in the same square box on a common
        // baseline, and every label reserves the same two lines, so rows line up
        // no matter how tall the icon or how long the name.
        let box = settings.iconPoints * 3
        let cellWidth = box + 44
        let labelHeight: CGFloat = 30

        return ScrollView {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: cellWidth),
                                         spacing: 12,
                                         alignment: .top)],
                      alignment: .center,
                      spacing: 16) {
                ForEach(model.entries) { entry in
                    VStack(spacing: 6) {
                        Image(nsImage: IconProvider.icon(for: entry,
                                                         settings: settings,
                                                         archive: model.kind == .zip))
                            .resizable()
                            .interpolation(.high)
                            .aspectRatio(contentMode: .fit)
                            .frame(maxWidth: box, maxHeight: box)
                            .frame(width: box, height: box, alignment: .bottom)

                        Text(DisplayName.of(entry, settings: settings))
                            .font(.system(size: 11))
                            .lineLimit(2)
                            .truncationMode(.middle)
                            .multilineTextAlignment(.center)
                            .frame(width: cellWidth, height: labelHeight, alignment: .top)
                    }
                    .frame(width: cellWidth)
                }
            }
            .padding(16)
        }
    }

    // MARK: Path bar

    private var pathBar: some View {
        let comps = (model.sourcePath as NSString).pathComponents.filter { $0 != "/" }
        return HStack(spacing: 4) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: "/"))
                .resizable().frame(width: 13, height: 13)
            ForEach(Array(comps.enumerated()), id: \.offset) { idx, c in
                if idx > 0 {
                    Image(systemName: "chevron.compact.right")
                        .font(.system(size: 9))
                        .foregroundStyle(.tertiary)
                }
                Text(c)
                    .font(.system(size: 11))
                    .foregroundStyle(idx == comps.count - 1 ? .primary : .secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .frame(height: 24)
        .background(Color(nsColor: .windowBackgroundColor))
    }
}

// MARK: - One row

private struct EntryRow: View {
    let entry: PreviewEntry
    let settings: PreviewSettings
    let archive: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(nsImage: IconProvider.icon(for: entry, settings: settings, archive: archive))
                .resizable()
                .interpolation(.high)
                .aspectRatio(contentMode: .fit)
                .frame(width: settings.iconPoints, height: settings.iconPoints)

            Text(DisplayName.of(entry, settings: settings))
                .font(.system(size: 13))
                .lineLimit(1)
                .truncationMode(.middle)

            Spacer(minLength: 12)

            Text(sizeText)
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .monospacedDigit()

            Text(dateText)
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
                .frame(width: 100, alignment: .trailing)
        }
        .padding(.leading, 16 + CGFloat(entry.depth) * 18)
        .padding(.trailing, 16)
        .frame(height: settings.rowHeight)
    }

    private var sizeText: String {
        if entry.isDirectory {
            if entry.childCount >= 0 {
                return "\(entry.childCount) item\(entry.childCount == 1 ? "" : "s")"
            }
            return "—"
        }
        guard entry.size >= 0 else { return "—" }
        return ByteCountFormatter.string(fromByteCount: entry.size, countStyle: .file)
    }

    private var dateText: String {
        guard let d = entry.modified else { return "" }
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .none
        return f.string(from: d)
    }
}

// MARK: - Display name

enum DisplayName {
    static func of(_ entry: PreviewEntry, settings: PreviewSettings) -> String {
        guard !settings.showExtensions, !entry.isDirectory else { return entry.name }
        let stem = (entry.name as NSString).deletingPathExtension
        return stem.isEmpty ? entry.name : stem
    }
}

// MARK: - Icons: exactly what Finder shows, thumbnails for images

enum IconProvider {
    static let imageExts: Set<String> = ["jpg", "jpeg", "png", "gif", "heic", "heif",
                                         "webp", "bmp", "tiff", "tif", "avif", "jp2"]

    static func icon(for entry: PreviewEntry, settings: PreviewSettings, archive: Bool) -> NSImage {
        // Real on-disk item: optional thumbnail for images, else Finder's own icon.
        if let path = entry.path {
            let ext = (entry.name as NSString).pathExtension.lowercased()
            if settings.showThumbnails, !archive, !entry.isDirectory,
               imageExts.contains(ext),
               let thumb = thumbnail(path: path, maxPixel: settings.iconPoints * 2) {
                return thumb
            }
            let base = NSWorkspace.shared.icon(forFile: path)
            // A Finder tag colours the folder in Finder, but NSWorkspace hands back the
            // plain blue folder — tint it ourselves. Folders carrying their own custom
            // icon (macOS folder customisation, or a classic Icon\r resource) already
            // come back correct, so leave those alone.
            if entry.isDirectory,
               let color = tagColor(path),
               !hasOwnArtwork(path) {
                let px = min(192, max(64, settings.iconPoints * 4))
                return recolored(base, to: color, pixelSize: px, cacheKey: "\(path)|\(px)")
            }
            return base
        }
        // Zip entry: system icon by type (archives are never unpacked for thumbnails).
        if entry.isDirectory { return NSWorkspace.shared.icon(for: .folder) }
        let ext = (entry.name as NSString).pathExtension
        if !ext.isEmpty, let ut = UTType(filenameExtension: ext.lowercased()) {
            return NSWorkspace.shared.icon(for: ut)
        }
        return NSWorkspace.shared.icon(for: .data)
    }

    /// The colour Finder shows for a tagged item. Tag names are the modern source
    /// of truth — the legacy label byte can disagree with them (a folder tagged
    /// Green can still carry label 1, "Gray"), so names win and the label is only
    /// a fallback for tags that carry a colour but no standard name.
    private static func tagColor(_ path: String) -> NSColor? {
        let values = try? URL(fileURLWithPath: path)
            .resourceValues(forKeys: [.tagNamesKey, .labelNumberKey])
        if let names = values?.tagNames {
            for name in names {
                if let c = color(forTagName: name) { return c }
            }
        }
        switch values?.labelNumber ?? 0 {
        case 1: return .systemGray
        case 2: return .systemGreen
        case 3: return .systemPurple
        case 4: return .systemBlue
        case 5: return .systemYellow
        case 6: return .systemRed
        case 7: return .systemOrange
        default: return nil
        }
    }

    private static func color(forTagName name: String) -> NSColor? {
        switch name.lowercased() {
        case "red":              return .systemRed
        case "orange":           return .systemOrange
        case "yellow":           return .systemYellow
        case "green":            return .systemGreen
        case "blue":             return .systemBlue
        case "purple":           return .systemPurple
        case "gray", "grey":     return .systemGray
        default:                 return nil
        }
    }

    /// True when the folder supplies artwork we must not recolour: a classic
    /// custom icon pasted in Get Info, or a macOS folder customisation that
    /// already names its own colour. A symbol-only customisation is still
    /// tinted, because there the colour comes from the tag.
    private static func hasOwnArtwork(_ path: String) -> Bool {
        if FileManager.default.fileExists(atPath: path + "/Icon\r") { return true }
        for key in ["com.apple.icon.folder#S", "com.apple.icon.folder"] {
            let len = getxattr(path, key, nil, 0, 0, 0)
            guard len > 0 else { continue }
            var buf = [UInt8](repeating: 0, count: len)
            guard getxattr(path, key, &buf, len, 0, 0) == len else { continue }
            let text = String(decoding: buf, as: UTF8.self).lowercased()
            if text.contains("\"col") { return true }   // e.g. {"col":...}
        }
        return false
    }

    private static let tintCache = NSCache<NSString, NSImage>()

    /// Recolour a folder icon by remapping each pixel's hue to the tag colour and
    /// scaling saturation/brightness, so gradients, the tab, and any symbol on the
    /// folder survive intact. Greyscale pixels stay grey.
    private static func recolored(_ img: NSImage, to target: NSColor,
                                  pixelSize: CGFloat, cacheKey: String) -> NSImage {
        if let hit = tintCache.object(forKey: cacheKey as NSString) { return hit }
        let px = max(16, Int(pixelSize))
        guard let rep = NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: px, pixelsHigh: px,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: px * 4, bitsPerPixel: 32) else { return img }

        // CoreGraphics only draws into premultiplied bitmaps, so the samples below
        // are premultiplied by alpha and have to be undone before any colour maths.
        guard let ctx = NSGraphicsContext(bitmapImageRep: rep) else { return img }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = ctx
        ctx.imageInterpolation = .high
        img.draw(in: NSRect(x: 0, y: 0, width: px, height: px))
        NSGraphicsContext.restoreGraphicsState()

        guard let data = rep.bitmapData else { return img }
        let t = target.usingColorSpace(.deviceRGB) ?? target
        let hue = t.hueComponent

        func straightSample(_ i: Int) -> (CGFloat, CGFloat, CGFloat)? {
            let alpha = data[i + 3]
            guard alpha > 0 else { return nil }
            let a = CGFloat(alpha) / 255
            func straight(_ v: UInt8) -> UInt8 {
                UInt8(max(0, min(255, (CGFloat(v) / a).rounded())))
            }
            return rgbToHSB(straight(data[i]), straight(data[i + 1]), straight(data[i + 2]))
        }

        // Calibrate against this icon's own brightest coloured pixel so the folder
        // body lands exactly on the tag colour, whatever artwork macOS handed us.
        var peakSat: CGFloat = 0, peakBri: CGFloat = 0
        for i in stride(from: 0, to: px * px * 4, by: 4) {
            guard let (_, sat, bri) = straightSample(i), sat > 0.02 else { continue }
            if sat * bri > peakSat * peakBri { peakSat = sat; peakBri = bri }
        }
        guard peakSat > 0, peakBri > 0 else { return img }
        let satScale = t.saturationComponent / peakSat
        let briScale = t.brightnessComponent / peakBri

        for i in stride(from: 0, to: px * px * 4, by: 4) {
            guard var (h, sat, bri) = straightSample(i), sat > 0.02 else { continue }
            let a = CGFloat(data[i + 3]) / 255
            h = hue
            sat = min(1, sat * satScale)
            bri = min(1, bri * briScale)
            let (r, g, b) = hsbToRGB(h, sat, bri)
            data[i]     = UInt8(max(0, min(255, (CGFloat(r) * a).rounded())))
            data[i + 1] = UInt8(max(0, min(255, (CGFloat(g) * a).rounded())))
            data[i + 2] = UInt8(max(0, min(255, (CGFloat(b) * a).rounded())))
        }

        let out = NSImage(size: NSSize(width: px, height: px))
        out.addRepresentation(rep)
        tintCache.setObject(out, forKey: cacheKey as NSString)
        return out
    }

    private static func rgbToHSB(_ r8: UInt8, _ g8: UInt8, _ b8: UInt8) -> (CGFloat, CGFloat, CGFloat) {
        let r = CGFloat(r8) / 255, g = CGFloat(g8) / 255, b = CGFloat(b8) / 255
        let maxV = max(r, g, b), minV = min(r, g, b)
        let delta = maxV - minV
        var h: CGFloat = 0
        if delta > 0 {
            if maxV == r      { h = (g - b) / delta + (g < b ? 6 : 0) }
            else if maxV == g { h = (b - r) / delta + 2 }
            else              { h = (r - g) / delta + 4 }
            h /= 6
        }
        return (h, maxV == 0 ? 0 : delta / maxV, maxV)
    }

    private static func hsbToRGB(_ h: CGFloat, _ s: CGFloat, _ v: CGFloat) -> (UInt8, UInt8, UInt8) {
        if s <= 0 { let g = UInt8(max(0, min(255, v * 255))); return (g, g, g) }
        let i = Int(h * 6) % 6
        let f = h * 6 - CGFloat(Int(h * 6))
        let p = v * (1 - s), q = v * (1 - f * s), t = v * (1 - (1 - f) * s)
        let (r, g, b): (CGFloat, CGFloat, CGFloat)
        switch i {
        case 0: (r, g, b) = (v, t, p)
        case 1: (r, g, b) = (q, v, p)
        case 2: (r, g, b) = (p, v, t)
        case 3: (r, g, b) = (p, q, v)
        case 4: (r, g, b) = (t, p, v)
        default:(r, g, b) = (v, p, q)
        }
        func c(_ x: CGFloat) -> UInt8 { UInt8(max(0, min(255, x * 255))) }
        return (c(r), c(g), c(b))
    }

    /// Fast, memory-safe downsampled thumbnail via ImageIO (never loads full image).
    private static func thumbnail(path: String, maxPixel: CGFloat) -> NSImage? {
        guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil) else {
            return nil
        }
        let opts: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixel * 2
        ]
        guard let cg = CGImageSourceCreateThumbnailAtIndex(src, 0, opts as CFDictionary) else {
            return nil
        }
        return NSImage(cgImage: cg, size: NSSize(width: maxPixel, height: maxPixel))
    }
}
