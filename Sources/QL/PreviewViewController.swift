import Cocoa
import Quartz
import SwiftUI

@objc(PreviewViewController)
final class PreviewViewController: NSViewController, QLPreviewingController {

    override func loadView() {
        self.view = NSView(frame: NSRect(x: 0, y: 0, width: 560, height: 420))
    }

    func preparePreviewOfFile(at url: URL) async throws {
        let model: PreviewModel
        do {
            model = try PreviewBuilder.build(from: url)
        } catch {
            model = PreviewModel(kind: .folder, title: url.lastPathComponent,
                                 sourcePath: url.path,
                                 entries: [], totalCount: 0, totalSize: -1,
                                 truncated: false,
                                 note: "Couldn't read this item.\n\(error.localizedDescription)")
        }

        await MainActor.run {
            // Clear any previous content (extensions get reused).
            for sub in self.view.subviews { sub.removeFromSuperview() }
            let host = NSHostingView(rootView: ContentListView(model: model))
            host.frame = self.view.bounds
            host.autoresizingMask = [.width, .height]
            self.view.addSubview(host)
        }
    }
}
