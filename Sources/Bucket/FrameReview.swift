import AppKit
import AVFoundation
import BucketCore
import SwiftUI

/// The review after a recording stops: the frame on screen, a timeline whose bars say how much the screen changed, and the
/// strip of chosen frames. It opens with nothing chosen: Space chooses or drops the frame on screen, "Automatic" fills in
/// Bucket's choice, ⏎ adds the choice to the bucket, Esc adds the automatic choice, ← → (or , .) step a sample, ⇧← ⇧→ jump between chosen frames. "Discard recording" throws it away.
/// The window is excluded from screen capture like every Bucket window, and gives the focus back when it closes.
final class FrameReview {
    enum Decision {
        /// The moments to keep, in seconds; `chosenByUser` is false when the automatic choice went through unchanged.
        case keep(times: [Double], chosenByUser: Bool)
        case discard
    }

    private var panel: ReviewPanel?
    private var model: FrameReviewModel?
    private var keys: Any?
    private var previousApp: NSRunningApplication?
    private var decided: ((Decision) -> Void)?

    var isOpen: Bool { panel != nil }
    /// For `bucket review --snapshot`.
    var contentView: NSView? { panel?.contentView }

    /// - Parameters:
    ///   - video: the raw .mov (still in the temporary folder).
    ///   - aspect: width / height of the recorded region.
    ///   - screen: where it opens, centered.
    func show(video: URL, analysis: RecordingAnalysis, aspect: CGFloat, on screen: NSScreen?, previousApp: NSRunningApplication?,
              decided: @escaping (Decision) -> Void) {
        close()
        self.decided = decided
        self.previousApp = previousApp
        let model = FrameReviewModel(video: video, analysis: analysis, aspect: aspect)
        model.finish = { [weak self] d in self?.finish(d) }
        self.model = model

        let host = NSHostingView(rootView: FrameReviewView(model: model))
        let size = host.fittingSize
        // Borderless: no title bar to hide, the rounded material is the whole window. Key all the same (`ReviewPanel`).
        let panel = ReviewPanel(contentRect: CGRect(origin: .zero, size: size), styleMask: [.borderless], backing: .buffered, defer: false)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        // Not by its background: a drag on the timeline would move the window instead of the playhead. Only the top band
        // (`WindowDragArea`) moves it, like a title bar.
        panel.isMovableByWindowBackground = false
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        panel.level = .floating
        panel.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        panel.sharingType = Recordable.sharingType
        panel.title = FrameReviewCopy.title(analysis.duration)
        panel.contentView = host
        let frame = (screen ?? NSScreen.main)?.visibleFrame ?? .zero
        panel.setFrameOrigin(CGPoint(x: frame.midX - size.width / 2, y: frame.midY - size.height / 2 + frame.height * 0.03))
        self.panel = panel

        // The keys belong to this window only while it is key; anything with ⌘ or ⌃ goes on as usual.
        keys = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, let model = self.model, event.window === self.panel,
                  event.modifierFlags.intersection([.command, .control, .option]).isEmpty else { return event }
            return model.key(event) ? nil : event
        }
        // Enters like the bucket panel (Motion.Panel.open): opacity 0→1 and scale .98→1, 180 ms outStrong, centered.
        // Reduce Motion: only the crossfade.
        let reduce = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        let enter = reduce ? Motion.Reduced.crossfade : Motion.Panel.open
        model.entered = reduce
        panel.alphaValue = 0
        NSApp.activate(ignoringOtherApps: true)
        panel.makeKeyAndOrderFront(nil)
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = enter.seconds
            ctx.timingFunction = enter.curve.timing
            panel.animator().alphaValue = 1
        }
        if !reduce { withAnimation(enter.curve.swiftUI(enter.seconds)) { model.entered = true } }
    }

    /// Back to the front (⌘⇧6 while it is open).
    func raise() {
        NSApp.activate(ignoringOtherApps: true)
        panel?.makeKeyAndOrderFront(nil)
    }

    private func finish(_ d: Decision) {
        let done = decided
        close(animated: true)
        done?(d)
    }

    /// `animated`: fades out (Motion.Panel.close, 120 ms outQuart, opacity only) while "Reading…" takes over at the pointer.
    /// The window is out of the way at once: no keys, no clicks, focus back to the app the user was in. A new review that
    /// opens meanwhile is a new window, so it never waits for the fade.
    func close(animated: Bool = false) {
        if let keys { NSEvent.removeMonitor(keys) }
        keys = nil
        model?.stop()
        model = nil
        decided = nil
        guard let panel else { return }
        self.panel = nil
        panel.ignoresMouseEvents = true
        previousApp?.activate()
        previousApp = nil
        guard animated else { panel.orderOut(nil); return }
        let exit = Motion.Panel.close
        NSAnimationContext.runAnimationGroup({ ctx in
            ctx.duration = exit.seconds
            ctx.timingFunction = exit.curve.timing
            panel.animator().alphaValue = 0
        }, completionHandler: {
            panel.orderOut(nil)
        })
    }
}

private final class ReviewPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

// MARK: Model

/// Lives on the main thread: the window drives it and the thumbnails come back to it there.
final class FrameReviewModel: ObservableObject, @unchecked Sendable { // main thread only; the thumbnail task hops back to it
    @Published private(set) var selection: FrameSelection
    /// Strip thumbnails by sample index, made from the video as frames get chosen.
    @Published private(set) var thumbs: [Int: NSImage] = [:]
    /// The frame on screen (the previous one stays until the next arrives, so a drag never flashes black).
    @Published private(set) var preview: NSImage?
    /// False until the window has entered (drives the .98→1 scale).
    @Published var entered = true
    /// "24 frames at most" shows for a moment after a refused choice.
    @Published private(set) var refused = false

    let aspect: CGFloat
    var finish: (FrameReview.Decision) -> Void = { _ in }

    private let generator: AVAssetImageGenerator
    private let big: AVAssetImageGenerator
    private var pending = Set<Int>()
    /// Full previews already made, by sample; dropped wholesale past `cacheCap` (a long recording, a long drag).
    private var cache: [Int: NSImage] = [:]
    private let cacheCap = 40
    private var wanted = -1
    private var refusedReset: DispatchWorkItem?

    init(video: URL, analysis: RecordingAnalysis, aspect: CGFloat) {
        selection = FrameSelection(analysis)
        self.aspect = aspect > 0 ? aspect : 16 / 10
        let asset = AVURLAsset(url: video)
        func make(_ size: CGSize) -> AVAssetImageGenerator {
            let g = AVAssetImageGenerator(asset: asset)
            g.appliesPreferredTrackTransform = true
            g.maximumSize = size
            g.requestedTimeToleranceBefore = CMTime(seconds: 0.05, preferredTimescale: 600)
            g.requestedTimeToleranceAfter = CMTime(seconds: 0.05, preferredTimescale: 600)
            return g
        }
        generator = make(CGSize(width: 240, height: 160))
        big = make(CGSize(width: 1760, height: 800)) // the preview at 2x
        show()
        loadThumbs()
    }

    var analysis: RecordingAnalysis { selection.analysis }
    func time(_ i: Int) -> Double { analysis.times[i] }

    func stop() {
        generator.cancelAllCGImageGeneration()
        big.cancelAllCGImageGeneration()
        wanted = -1
    }

    // Edits: each one moves the picture and fills the strip.
    func edit(_ change: (inout FrameSelection) -> Void) {
        let before = selection.cursor
        change(&selection)
        if selection.cursor != before { show() }
        loadThumbs()
    }

    func toggle() {
        var ok = true
        edit { ok = $0.toggle() }
        if !ok { refuse() }
    }

    func commit() {
        guard selection.canCommit else { NSSound.beep(); return }
        finish(.keep(times: selection.orderedTimes, chosenByUser: selection.preset != .automatic))
    }

    func automatic() {
        finish(.keep(times: analysis.automatic.map(time), chosenByUser: false))
    }

    func discard() { finish(.discard) }

    /// True when the key was ours.
    func key(_ event: NSEvent) -> Bool {
        let shift = event.modifierFlags.contains(.shift)
        switch event.keyCode {
        case 49: toggle()                                                      // space
        case 36, 76: commit()                                                  // return, enter
        case 53: automatic()                                                   // esc
        case 123: edit { shift ? $0.jumpChosen(false) : $0.step(-1) }          // ←
        case 124: edit { shift ? $0.jumpChosen(true) : $0.step(1) }            // →
        default:
            switch event.charactersIgnoringModifiers {
            case ",": edit { $0.step(-1) }
            case ".": edit { $0.step(1) }
            default: return false
            }
        }
        return true
    }

    /// Latest wins: a result for a sample the cursor already left is cached but not shown.
    private func show() {
        let i = selection.cursor
        wanted = i
        if let hit = cache[i] { preview = hit; return }
        let t = CMTime(seconds: time(i), preferredTimescale: 600), big = big
        Task { [weak self] in
            let image = try? await big.image(at: t).image
            DispatchQueue.main.async {
                guard let self, let image else { return }
                let ns = NSImage(cgImage: image, size: CGSize(width: image.width, height: image.height))
                if self.cache.count >= self.cacheCap { self.cache.removeAll() }
                self.cache[i] = ns
                if self.wanted == i { self.preview = ns }
            }
        }
    }

    private func refuse() {
        NSSound.beep()
        refused = true
        refusedReset?.cancel()
        let w = DispatchWorkItem { [weak self] in self?.refused = false }
        refusedReset = w
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6, execute: w)
    }

    private func loadThumbs() {
        for i in selection.ordered where thumbs[i] == nil && !pending.contains(i) {
            pending.insert(i)
            let t = CMTime(seconds: time(i), preferredTimescale: 600), generator = generator
            Task { [weak self] in
                let image = try? await generator.image(at: t).image
                DispatchQueue.main.async {
                    guard let self else { return }
                    self.pending.remove(i)
                    if let image { self.thumbs[i] = NSImage(cgImage: image, size: CGSize(width: image.width, height: image.height)) }
                }
            }
        }
    }
}

// MARK: Views

private let accent = Color(nsColor: Glyph.accent)

extension Motion.Curve {
    /// The same cubic-bezier as a SwiftUI animation.
    func swiftUI(_ seconds: Double) -> Animation {
        .timingCurve(Double(c1x), Double(c1y), Double(c2x), Double(c2y), duration: seconds)
    }
}
private let mono = Font.system(size: 11, weight: .semibold, design: .monospaced)

private func stamp(_ t: Double) -> String {
    let s = max(0, t)
    return "\(Int(s) / 60):" + String(format: "%04.1f", s.truncatingRemainder(dividingBy: 60))
}

private struct FrameReviewView: View {
    @ObservedObject var model: FrameReviewModel
    static let width: CGFloat = 880

    var body: some View {
        let sel = model.selection
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                (Text(FrameReviewCopy.title(model.analysis.duration)).font(.system(size: 15, weight: .semibold))
                 + Text(" · " + FrameReviewCopy.subtitle).foregroundColor(.secondary))
                    .overlay(WindowDragArea())
                Spacer()
                PresetPicker(model: model)
            }
            // The whole band, margins included, is the handle; the presets sit on top and keep their clicks.
            .background(WindowDragArea().padding(EdgeInsets(top: -16, leading: -18, bottom: -6, trailing: -18)))
            Preview(model: model)
            Timeline(model: model).frame(height: 56).padding(.horizontal, 4)
            HStack {
                Text("0:00")
                Spacer()
                Text(FrameReviewCopy.timelineHint)
                Spacer()
                Text(RecordingClock.format(model.analysis.duration))
            }
            .font(.system(size: 11, design: .monospaced)).foregroundColor(.secondary).padding(.horizontal, 4)
            Strip(model: model)
            Divider()
            HStack(spacing: 10) {
                Button(FrameReviewCopy.discard) { model.discard() }.buttonStyle(.plain).foregroundColor(.secondary)
                Spacer()
                if model.refused { Text(FrameReviewCopy.full).foregroundColor(accent) }
                Text(FrameReviewCopy.escHint).foregroundColor(.secondary)
                Button { model.commit() } label: {
                    HStack(spacing: 6) { Text(FrameReviewCopy.commit(sel.chosen.count)).fontWeight(.semibold); Keycap("⏎", light: true) }
                        .padding(.horizontal, 6).padding(.vertical, 2)
                }
                .buttonStyle(.borderedProminent).tint(accent).disabled(!sel.canCommit)
            }
        }
        .padding(EdgeInsets(top: 16, leading: 18, bottom: 14, trailing: 18))
        .frame(width: Self.width)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Color.primary.opacity(0.12), lineWidth: 0.5))
        .scaleEffect(model.entered ? 1 : Motion.Panel.openScaleFrom)
    }
}

/// Drags the window, and nothing else does: the review's title bar.
private struct WindowDragArea: NSViewRepresentable {
    final class Handle: NSView {
        override func mouseDown(with event: NSEvent) { window?.performDrag(with: event) }
    }
    func makeNSView(context: Context) -> NSView { Handle() }
    func updateNSView(_ nsView: NSView, context: Context) {}
}

private struct Keycap: View {
    let text: String
    var light = false
    init(_ text: String, light: Bool = false) { self.text = text; self.light = light }
    var body: some View {
        Text(text).font(.system(size: 10, weight: .semibold))
            .padding(.horizontal, 5).padding(.vertical, 2)
            .background(RoundedRectangle(cornerRadius: 5).fill(light ? Color.white.opacity(0.25) : Color.primary.opacity(0.08)))
    }
}

private struct PresetPicker: View {
    @ObservedObject var model: FrameReviewModel
    var body: some View {
        let sel = model.selection
        HStack(spacing: 2) {
            ForEach(FrameSelection.Preset.allCases, id: \.self) { p in
                let on = sel.preset == p
                Button { model.edit { $0.apply(p) } } label: {
                    Text(FrameReviewCopy.preset(p, sel.indices(p).count))
                        .padding(.horizontal, 10).padding(.vertical, 3)
                        .background(RoundedRectangle(cornerRadius: 5).fill(on ? Color(nsColor: .controlBackgroundColor) : .clear)
                            .shadow(color: .black.opacity(on ? 0.12 : 0), radius: 1, y: 1))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(2)
        .background(RoundedRectangle(cornerRadius: 7).fill(Color.primary.opacity(0.06)))
    }
}

private struct Preview: View {
    @ObservedObject var model: FrameReviewModel
    var body: some View {
        let sel = model.selection, chosen = sel.isCursorChosen
        HStack {
            Spacer(minLength: 0)
            ZStack {
                Color.black
                if let img = model.preview { Image(nsImage: img).resizable().interpolation(.high).aspectRatio(contentMode: .fit) }
            }
                .aspectRatio(model.aspect, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(accent, lineWidth: chosen ? 3 : 0))
                .overlay(alignment: .topLeading) {
                    Text(stamp(model.time(sel.cursor))).font(.system(size: 12, weight: .semibold, design: .monospaced)).foregroundColor(.white)
                        .padding(.horizontal, 7).padding(.vertical, 2)
                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.black.opacity(0.6))).padding(10)
                }
                .overlay(alignment: .bottomTrailing) {
                    Button { model.toggle() } label: {
                        HStack(spacing: 6) {
                            Text(chosen ? FrameReviewCopy.drop : "+ " + FrameReviewCopy.choose)
                            Keycap(L("Space", "Espacio"), light: !chosen)
                        }
                        .padding(.horizontal, 4).padding(.vertical, 1)
                    }
                    .buttonStyle(.borderedProminent).tint(chosen ? Color(nsColor: .controlBackgroundColor) : accent)
                    .foregroundColor(chosen ? .primary : .white)
                    .padding(10)
                }
            Spacer(minLength: 0)
        }
        // As tall as the region's shape needs, never more than 400: a wide strip of screen does not leave a black band.
        .frame(height: min(400, (FrameReviewView.width - 36) / model.aspect))
    }
}

/// One bar per sample (its height is how much the screen changed there), a pin per chosen frame, the playhead. Click or drag
/// anywhere to look.
private struct Timeline: View {
    @ObservedObject var model: FrameReviewModel
    var body: some View {
        let sel = model.selection, a = model.analysis
        let top = max(a.scores.dropFirst().max() ?? 0, 0.0001)
        let changed = Set(a.changed)
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            ZStack(alignment: .topLeading) {
                Canvas { ctx, size in
                    ctx.fill(Path(CGRect(x: 0, y: size.height - 1, width: size.width, height: 1)), with: .color(.primary.opacity(0.18)))
                    let barW: CGFloat = max(1, min(3, size.width / CGFloat(max(1, a.times.count)) - 1))
                    for i in a.times.indices {
                        let bh = 4 + 30 * CGFloat((a.scores[i] / top).squareRoot())
                        let x = CGFloat(sel.position(i)) * size.width - barW / 2
                        ctx.fill(Path(CGRect(x: x, y: size.height - bh, width: barW, height: bh)),
                                 with: .color(.primary.opacity(changed.contains(i) ? 0.45 : 0.2)))
                    }
                    for i in sel.ordered {
                        let x = CGFloat(sel.position(i)) * size.width
                        ctx.fill(Path(CGRect(x: x - 1, y: 8, width: 2, height: size.height - 8)), with: .color(accent.opacity(0.5)))
                    }
                }
                ForEach(sel.ordered, id: \.self) { i in
                    Circle().fill(accent).overlay(Circle().strokeBorder(.white, lineWidth: 2))
                        .frame(width: 12, height: 12).shadow(color: .black.opacity(0.3), radius: 1.5, y: 1)
                        .position(x: CGFloat(sel.position(i)) * w, y: 6)
                }
                Rectangle().fill(Color.primary).frame(width: 2, height: h + 8)
                    .position(x: CGFloat(sel.position(sel.cursor)) * w, y: h / 2)
            }
            .contentShape(Rectangle())
            .gesture(DragGesture(minimumDistance: 0).onChanged { v in
                let f = Double(v.location.x / max(1, w))
                model.edit { $0.seek(fraction: f) }
            })
        }
    }
}

private struct Strip: View {
    @ObservedObject var model: FrameReviewModel
    var body: some View {
        let sel = model.selection
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    if sel.ordered.isEmpty {
                        Text(FrameReviewCopy.empty).foregroundColor(.secondary).padding(.leading, 4)
                    }
                    ForEach(Array(sel.ordered.enumerated()), id: \.element) { n, i in
                        ZStack {
                            if let img = model.thumbs[i] { Image(nsImage: img).resizable().aspectRatio(contentMode: .fill) } else { Color.black }
                        }
                        .frame(width: 104, height: 72).clipped()
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                        .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.primary, lineWidth: i == sel.cursor ? 2 : 0))
                        .overlay(alignment: .bottomLeading) {
                            Text("\(n + 1) · \(stamp(model.time(i)))").font(mono).foregroundColor(.white)
                                .padding(.horizontal, 4).background(RoundedRectangle(cornerRadius: 4).fill(Color.black.opacity(0.6))).padding(4)
                        }
                        .overlay(alignment: .topTrailing) {
                            Button { model.edit { $0.remove(i) } } label: {
                                Image(systemName: "xmark").font(.system(size: 9, weight: .bold)).foregroundColor(.white)
                                    .frame(width: 18, height: 18).background(Circle().fill(Color.black.opacity(0.6)))
                            }
                            .buttonStyle(.plain).padding(3)
                        }
                        .onTapGesture { model.edit { $0.go(i) } }
                        .id(i)
                    }
                }
                .padding(.vertical, 4).padding(.horizontal, 2)
            }
            .frame(height: 82)
            // No animation: the cursor moves with ← → and the drag, and the strip has to keep up, not trail behind.
            .onChange(of: sel.cursor) { _, c in if sel.chosen.contains(c) { proxy.scrollTo(c, anchor: .center) } }
        }
    }
}
