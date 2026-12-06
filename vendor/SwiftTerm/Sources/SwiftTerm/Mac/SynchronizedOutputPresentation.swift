#if os(macOS)
import AppKit

/// AppKit can request drawing independently of the PTY display scheduler.
/// Retain one visible, completed surface while DECSET 2026 mutates live cells.
/// The image excludes subviews (caret/IME) and the layer's theme background.
final class SynchronizedOutputPresentation {
    private weak var view: TerminalView?
    private var image: NSImage?
    private var size = NSSize.zero
    private var capturing = false
    private var active = false
    private var refreshAfterCommit = false
    private var expiry: DispatchWorkItem?

    init(view: TerminalView) { self.view = view }

    func setActive(_ value: Bool) {
        expiry?.cancel(); expiry = nil
        active = value
        if value {
            guard let view, !capturing else { return }
            if image != nil && size == view.bounds.size && !refreshAfterCommit { return }
            image = nil
            refreshAfterCommit = false
            guard view.window != nil, view.bounds.width > 0, view.bounds.height > 0 else { return }
            guard view.bounds.width.isFinite, view.bounds.height.isFinite else { return }
            // Bound memory on very large/high-DPI displays. Only the temporary
            // held surface may be downsampled; normal text keeps native resolution.
            let scale = min(view.window?.backingScaleFactor ?? 1,
                sqrt(CGFloat(16 * 1024 * 1024) / (view.bounds.width * view.bounds.height)),
                16384 / max(view.bounds.width, view.bounds.height))
            let width = Int(floor(view.bounds.width * scale)), height = Int(floor(view.bounds.height * scale))
            guard width > 0, height > 0,
                  let bitmap = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
                    bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                    colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
                  let context = NSGraphicsContext(bitmapImageRep: bitmap) else { return }
            bitmap.size = view.bounds.size
            capturing = true
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = context
            context.cgContext.scaleBy(x: scale, y: scale)
            context.cgContext.translateBy(x: -view.bounds.minX, y: -view.bounds.minY)
            context.cgContext.clear(view.bounds)
            view.draw(view.bounds)
            NSGraphicsContext.restoreGraphicsState()
            capturing = false
            let snapshot = NSImage(size: view.bounds.size); snapshot.addRepresentation(bitmap)
            image = snapshot; size = view.bounds.size
        } else {
            // Several complete frames can arrive before AppKit paints once.
            // Reuse their last visible image rather than recapturing every batch.
            let work = DispatchWorkItem { [weak self] in
                guard let self, !self.active else { return }
                self.image = nil
            }
            expiry = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2, execute: work)
        }
    }

    func draw(in bounds: NSRect) -> Bool {
        guard active, !capturing else { return false }
        // A renderer can meet only in-progress frames in a busy stream. Honor
        // its demand at the next begin (a safe committed state), without doing
        // expensive captures for unpainted, coalesced protocol batches.
        refreshAfterCommit = true
        if let image, size == bounds.size {
            image.draw(in: bounds, from: .zero, operation: .copy, fraction: 1, respectFlipped: true, hints: nil)
        }
        // No completed surface exists on a newly attached/resized view. Wait
        // for commit or the protocol watchdog instead of showing partial cells.
        return true
    }

    func didDraw() {
        guard !active, !capturing else { return }
        image = nil; refreshAfterCommit = false
    }
}
#endif
