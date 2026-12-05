import AppKit
import BucketCore
import SwiftUI

/// What the settings window shows, read fresh from where each setting lives (UserDefaults, Carbon, the companion).
struct SettingsSnapshot: Equatable {
    var followCursor = true
    var login = LoginItem.State.off
    var retention = Retention.standard
    var skill = AgentSkill.State.notInstalled
    var claudeCodeFound = false
    var readText = true
    var copiedTextJoins = false
    var format = PasteFormat.bare
    var captureShortcut = Shortcut.presets[0].id
    var recordingLimit = RecordingLimit.standard
    /// Shortcuts another app holds, by row id (capture, record, recopy, clear).
    var taken: Set<String> = []
    /// Cmd+Shift+4 is Bucket's capture shortcut and the macOS one is still on.
    var nativeConflict = false
}

/// What the window can change. Each closure goes through the same path the menu used, so the side effects are the same
/// (re-staging the bucket, the OCR backfill, the shortcut switch that keeps the old one if the new one is taken).
struct SettingsActions {
    var read: () -> SettingsSnapshot = { SettingsSnapshot() }
    var setFollowCursor: (Bool) -> Void = { _ in }
    var setReadText: (Bool) -> Void = { _ in }
    var setCopiedTextJoins: (Bool) -> Void = { _ in }
    var setFormat: (PasteFormat) -> Void = { _ in }
    /// False: another app holds it, the previous one stays.
    var setCaptureShortcut: (String) -> Bool = { _ in false }
    var setRecordingLimit: (RecordingLimit) -> Void = { _ in }
    var openArchive: () -> Void = {}
    /// nil when it worked; otherwise what macOS said.
    var setOpenAtLogin: (Bool) -> String? = { _ in nil }
    /// How many captures a retention would delete right now (the bucket and the last batch excluded).
    var retentionPreview: (Retention) -> Int = { _ in 0 }
    /// Saves it and sweeps the archive.
    var setRetention: (Retention) -> Void = { _ in }
    var archivePath: String = "~/Bucket"
}

final class SettingsModel: ObservableObject {
    @Published var snapshot = SettingsSnapshot()
    @Published var pane: SettingsPane = .general
    /// The last capture shortcut switch failed: the pane says so until the next change.
    @Published var shortcutRefused = false
    /// The last "Open at login" change failed: what macOS said, until the next change.
    @Published var loginError: String?
    /// The last skill install or removal failed: why.
    @Published var skillError: String?
    /// "Copied" on the permission's button for a moment.
    @Published var permissionCopied = false
    let actions: SettingsActions

    init(actions: SettingsActions) {
        self.actions = actions
        snapshot = actions.read()
    }

    func refresh() { snapshot = actions.read() }

    func binding<T>(_ key: WritableKeyPath<SettingsSnapshot, T>, _ apply: @escaping (T) -> Void) -> Binding<T> {
        Binding(get: { self.snapshot[keyPath: key] },
                set: { value in apply(value); self.refresh() })
    }
}

enum SettingsPane: String, CaseIterable, Identifiable {
    case general, capture, paste, recording, shortcuts, agents, about
    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: return L("General", "General")
        case .capture: return L("Capture", "Captura")
        case .paste: return L("Paste", "Pegado")
        case .recording: return L("Recording", "Grabación")
        case .shortcuts: return L("Shortcuts", "Atajos")
        case .agents: return L("Agents", "Agentes")
        case .about: return L("About", "Acerca de")
        }
    }

    var subtitle: String {
        switch self {
        case .general: return L("How Bucket starts and shows itself", "Cómo arranca y se muestra Bucket")
        case .capture: return L("Screenshots go straight into the bucket", "Las capturas van directo al bucket")
        case .paste: return L("What ⌘V hands to the app in front", "Qué recibe con ⌘V la app de delante")
        case .recording: return L("Screen recordings of a region", "Grabaciones de una región de la pantalla")
        case .shortcuts: return L("Global shortcuts Bucket listens to", "Atajos globales que escucha Bucket")
        case .agents: return L("Let Claude Code find your old screenshots", "Que Claude Code encuentre tus capturas anteriores")
        case .about: return L("Screenshots for your agents, one paste away", "Capturas para tus agentes, a un pegado de distancia")
        }
    }

    var symbol: String {
        switch self {
        case .general: return "gearshape.fill"
        case .capture: return "camera.viewfinder"
        case .paste: return "doc.on.clipboard.fill"
        case .recording: return "record.circle"
        case .shortcuts: return "command"
        case .agents: return "sparkles"
        case .about: return "info.circle.fill"
        }
    }

    var tint: Color {
        switch self {
        case .general: return Color(red: 0.55, green: 0.56, blue: 0.60)
        case .capture: return Color(red: 0.16, green: 0.49, blue: 0.98)
        case .paste: return Color(red: 0.98, green: 0.58, blue: 0.13)
        case .recording: return Color(red: 0.95, green: 0.25, blue: 0.27)
        case .shortcuts: return Color(red: 0.55, green: 0.36, blue: 0.96)
        case .agents: return Color(red: 0.93, green: 0.30, blue: 0.55)
        case .about: return Color(red: 0.13, green: 0.70, blue: 0.62)
        }
    }

    /// Words the sidebar search matches besides the title, in both languages (a search in either finds the pane).
    var keywords: String {
        switch self {
        case .general: return "keep delete retention days old storage space conservar borrar días antiguas espacio login startup launch open follow cursor menu bar archive folder finder inicio sesión arrancar seguir cursor barra de menús archivo carpeta"
        case .capture: return "shortcut screenshot ocr read text search atajo captura leer texto buscar"
        case .paste: return "format paths numbered clipboard copied text terminal formato rutas numeradas portapapeles texto copiado"
        case .recording: return "limit minutes video límite minutos vídeo"
        case .shortcuts: return "keys hotkeys taken conflict teclas ocupado conflicto"
        case .agents: return "claude code skill agent search ai permission agente buscar permiso ia"
        case .about: return "version github versión"
        }
    }
}

/// Words the menu and the settings window share.
enum SettingsCopy {
    static var windowTitle: String { L("Bucket Settings", "Ajustes de Bucket") }
    static var recordRegion: String { L("Record a region", "Grabar una región") }
    static func taken(_ keys: String) -> String { L("\(keys) is taken by another app", "\(keys) lo tiene otra app") }
    static var nativeConflict: String {
        L("⌘⇧4 is also on in macOS (Keyboard Shortcuts › Screenshots)",
          "⌘⇧4 también está activo en macOS (Funciones rápidas de teclado › Capturas de pantalla)")
    }
}

// MARK: Window

/// One settings window, Raycast-style: sidebar of colored tiles, panes of grouped rows with the control on the right.
final class SettingsWindowController: NSObject, NSWindowDelegate {
    private let model: SettingsModel
    private var window: NSWindow?

    init(actions: SettingsActions) {
        model = SettingsModel(actions: actions)
        super.init()
    }

    var isOpen: Bool { window?.isVisible == true }

    func show(_ pane: SettingsPane? = nil) {
        if let pane { model.pane = pane }
        model.shortcutRefused = false
        model.loginError = nil
        model.skillError = nil
        model.refresh()
        let window = self.window ?? makeWindow()
        self.window = window
        if !window.isVisible { window.center() }
        // A menu bar app (accessory): without activating, the window opens behind the app in front.
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    private func makeWindow() -> NSWindow {
        let host = NSHostingController(rootView: SettingsRoot(model: model))
        let window = NSWindow(contentViewController: host)
        window.styleMask = [.titled, .closable, .miniaturizable, .fullSizeContentView]
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.title = SettingsCopy.windowTitle
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.setContentSize(NSSize(width: 780, height: 560))
        window.delegate = self
        window.setFrameAutosaveName("BucketSettings")
        return window
    }

    /// Back from another app (or System Settings): the shortcuts may have been freed or taken meanwhile.
    func windowDidBecomeKey(_ notification: Notification) { model.refresh() }
}

// MARK: Views

private struct SettingsRoot: View {
    @ObservedObject var model: SettingsModel
    @State private var query = ""

    var body: some View {
        HStack(spacing: 0) {
            sidebar
                .frame(width: 228)
                .background(VisualEffect(material: .sidebar))
            Rectangle().fill(Color.primary.opacity(0.08)).frame(width: 1)
            ScrollView {
                pane(model.pane)
                    .padding(.horizontal, 28)
                    .padding(.top, 36)
                    .padding(.bottom, 28)
                    .frame(maxWidth: .infinity, alignment: .top)
            }
            .background(Color(nsColor: .windowBackgroundColor))
        }
        .frame(minWidth: 720, minHeight: 480)
        .ignoresSafeArea()
    }

    private var shownPanes: [SettingsPane] {
        let q = query.trimmingCharacters(in: .whitespaces).lowercased()
        guard !q.isEmpty else { return SettingsPane.allCases }
        return SettingsPane.allCases.filter { "\($0.title) \($0.keywords)".lowercased().contains(q) }
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 2) {
            SearchField(text: $query)
                .padding(.bottom, 14)
            ForEach(shownPanes) { p in
                SidebarRow(pane: p, selected: p == model.pane) { model.pane = p }
                if p == .general && shownPanes.count == SettingsPane.allCases.count {
                    Spacer().frame(height: 14)
                }
            }
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.top, 48) // below the traffic lights
    }

    @ViewBuilder private func pane(_ p: SettingsPane) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            PaneHeader(pane: p)
            switch p {
            case .general: GeneralPane(model: model)
            case .capture: CapturePane(model: model)
            case .paste: PastePane(model: model)
            case .recording: RecordingPane(model: model)
            case .shortcuts: ShortcutsPane(model: model)
            case .agents: AgentsPane(model: model)
            case .about: AboutPane()
            }
        }
        .frame(maxWidth: 560)
    }
}

private struct GeneralPane: View {
    @ObservedObject var model: SettingsModel
    var body: some View {
        Card {
            ToggleRow(title: L("Open at login", "Abrir al iniciar sesión"),
                      caption: model.snapshot.login == .unavailable
                        ? L("Only from Bucket.app in Applications.", "Solo desde Bucket.app en Aplicaciones.")
                        : L("Bucket starts by itself when you log in to your Mac.", "Bucket se abre solo al iniciar sesión en el Mac."),
                      isOn: Binding(get: { [.on, .needsApproval].contains(model.snapshot.login) },
                                    set: { on in model.loginError = model.actions.setOpenAtLogin(on); model.refresh() }))
                .disabled(model.snapshot.login == .unavailable)
            if model.snapshot.login == .needsApproval {
                CardDivider()
                Notice(text: L("macOS is waiting for your OK in System Settings › General › Login Items.",
                               "macOS espera tu permiso en Ajustes del Sistema › General › Ítems de inicio."),
                       action: (L("Open", "Abrir"), LoginItem.openSystemSettings))
            }
            if let error = model.loginError {
                CardDivider()
                Notice(text: L("Could not change it: ", "No se pudo cambiar: ") + error)
            }
        }
        Card {
            ToggleRow(title: L("Follow the cursor", "Seguir el cursor"),
                      caption: L("The bucket rides next to the pointer. Off: it lives in the menu bar and drops down when you paste.",
                                 "El bucket acompaña al puntero. Desactivado: vive en la barra de menús y baja cuando pegas."),
                      isOn: model.binding(\.followCursor, model.actions.setFollowCursor))
        }
        Card {
            Row(title: L("Keep screenshots", "Conservar las capturas"), caption: retentionCaption) {
                Picker("", selection: Binding(get: { model.snapshot.retention }, set: choose)) {
                    ForEach(Retention.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .labelsHidden()
                .fixedSize()
            }
            CardDivider()
            Row(title: L("Archive", "Archivo"), caption: model.actions.archivePath) {
                Button(PanelCopy.showInFinder) { model.actions.openArchive() }
            }
        }
        .alert(pendingTitle, isPresented: Binding(get: { pending != nil }, set: { if !$0 { pending = nil } })) {
            Button(L("Delete", "Borrar"), role: .destructive) {
                if let p = pending { model.actions.setRetention(p.retention); model.refresh() }
                pending = nil
            }
            Button(L("Cancel", "Cancelar"), role: .cancel) { pending = nil }
        } message: {
            Text(L("They are older than \(pending?.retention.title ?? ""). They are deleted for good: they do not go to the Trash.",
                   "Tienen más de \(pending?.retention.title ?? ""). Se borran para siempre: no van a la Papelera."))
        }
    }

    /// A retention that deletes something right away asks first, with the count.
    @State private var pending: (retention: Retention, count: Int)?

    private var pendingTitle: String {
        let n = pending?.count ?? 0
        return n == 1 ? L("Delete 1 capture now?", "¿Borrar 1 captura ahora?") : L("Delete \(n) captures now?", "¿Borrar \(n) capturas ahora?")
    }

    private func choose(_ r: Retention) {
        guard r != model.snapshot.retention else { return }
        let n = model.actions.retentionPreview(r)
        if n > 0 { pending = (r, n) } else { model.actions.setRetention(r); model.refresh() }
    }

    private var retentionCaption: String {
        model.snapshot.retention == .never
            ? L("Everything stays in the archive until you delete it.", "Todo queda en el archivo hasta que lo borres tú.")
            : L("Older screenshots and recordings are deleted for good, originals included. What is in the bucket stays.",
                "Las capturas y grabaciones más antiguas se borran para siempre, con sus originales. Lo que está en el bucket se queda.")
    }
}

private struct CapturePane: View {
    @ObservedObject var model: SettingsModel
    var body: some View {
        Card {
            Row(title: L("Capture shortcut", "Atajo de captura"),
                caption: L("Select a region; the screenshot lands in the bucket and the clipboard is ready.",
                           "Selecciona una región: la captura cae en el bucket y el portapapeles queda listo.")
                + (model.snapshot.captureShortcut == "cmdShift4"
                   ? L(" ⌘⇧4 replaces the macOS area screenshot.", " ⌘⇧4 reemplaza la captura de área de macOS.") : "")) {
                Picker("", selection: model.binding(\.captureShortcut) { id in
                    model.shortcutRefused = !model.actions.setCaptureShortcut(id)
                }) {
                    ForEach(Shortcut.presets, id: \.id) { Text($0.symbols.joined(separator: " ")).tag($0.id) }
                }
                .labelsHidden()
                .fixedSize()
            }
            if model.shortcutRefused {
                CardDivider()
                Notice(text: L("That shortcut is taken by another app. The previous one stays.", "Ese atajo lo tiene otra app. Se mantiene el anterior."))
            } else if model.snapshot.taken.contains("capture") {
                CardDivider()
                Notice(text: SettingsCopy.taken(Shortcut.capture.symbols.joined()))
            }
            if model.snapshot.nativeConflict {
                CardDivider()
                Notice(text: SettingsCopy.nativeConflict + L(". Turn it off there, or pick another shortcut.", ". Desactívalo ahí o elige otro atajo."))
            }
        }
        Card {
            ToggleRow(title: L("Read text in screenshots", "Leer el texto de las capturas"),
                      caption: L("Read on this Mac with Apple Vision, so you can search screenshots by what they say.",
                                 "Se lee en este Mac con Apple Vision, para buscar las capturas por lo que dicen."),
                      isOn: model.binding(\.readText, model.actions.setReadText))
        }
    }
}

private struct PastePane: View {
    @ObservedObject var model: SettingsModel
    var body: some View {
        Card {
            Row(title: L("Paste format", "Formato de pegado"), caption: L("How the paths are written when you paste in a terminal or an editor.", "Cómo se escriben las rutas al pegar en una terminal o un editor.")) {
                Picker("", selection: model.binding(\.format, model.actions.setFormat)) {
                    ForEach(PasteFormat.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .labelsHidden()
                .fixedSize()
            }
        }
        Card {
            ToggleRow(title: CopiedTextSetting.menuTitle,
                      caption: L("Copy text while the bucket waits and it travels with it.", "El texto que copias mientras el bucket espera viaja con él.") + " " + CopiedTextSetting.helpLine,
                      isOn: model.binding(\.copiedTextJoins, model.actions.setCopiedTextJoins))
        }
    }
}

private struct RecordingPane: View {
    @ObservedObject var model: SettingsModel
    var body: some View {
        Card {
            Row(title: L("Recording limit", "Límite de grabación"), caption: RecordingLimit.helpLine + L(". The last 10 seconds count down.", ". Los últimos 10 segundos son una cuenta atrás.")) {
                Picker("", selection: model.binding(\.recordingLimit, model.actions.setRecordingLimit)) {
                    ForEach(RecordingLimit.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .labelsHidden()
                .fixedSize()
            }
        }
    }
}

private struct ShortcutsPane: View {
    @ObservedObject var model: SettingsModel
    var body: some View {
        Card {
            ShortcutRow(title: L("Capture", "Capturar"), caption: L("Change it in Capture.", "Se cambia en Captura."), keys: Shortcut.capture.symbols,
                        taken: model.snapshot.taken.contains("capture"))
            CardDivider()
            ShortcutRow(title: SettingsCopy.recordRegion, caption: L("Press again to stop.", "Otra vez para detener."), keys: ["⌘", "⇧", "6"],
                        taken: model.snapshot.taken.contains("record"))
            CardDivider()
            ShortcutRow(title: L("Copy batch / Re-copy last batch", "Copiar lote / Recopiar el último"),
                        caption: L("Copies the bucket now; with it empty, the last batch again.", "Copia el bucket ya; si está vacío, otra vez el último lote."),
                        keys: ["⌥", "⇧", "V"], taken: model.snapshot.taken.contains("recopy"))
            CardDivider()
            ShortcutRow(title: PanelCopy.clear, caption: L("Empties it by hand. The archive keeps every screenshot.", "Lo vacía a mano. El archivo conserva todas las capturas."),
                        keys: ["⌥", "⇧", "X"], taken: model.snapshot.taken.contains("clear"))
        }
        if model.snapshot.nativeConflict {
            Card { Notice(text: SettingsCopy.nativeConflict + ".") }
        }
    }
}

private struct AgentsPane: View {
    @ObservedObject var model: SettingsModel

    /// Where this copy of Bucket runs: the skill calls the one in /Applications, or in ~/Applications.
    private var binary: String? {
        guard Bundle.main.bundleURL.pathExtension == "app" else { return nil }
        return Bundle.main.executableURL?.path
    }
    private var inSkillPath: Bool {
        guard let binary else { return true }
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return binary == "/Applications/Bucket.app/Contents/MacOS/Bucket" || binary == home + "/Applications/Bucket.app/Contents/MacOS/Bucket"
    }
    private var folder: String { (AgentSkill.directory().path as NSString).abbreviatingWithTildeInPath }

    var body: some View {
        Card {
            VStack(alignment: .leading, spacing: 8) {
                Text(L("Bucket keeps every screenshot in ~/Bucket and reads the text in it, even after you paste and the bucket empties. "
                       + "The bucket-search skill teaches Claude Code to search that archive.",
                       "Bucket guarda todas las capturas en ~/Bucket y lee su texto, aunque ya las hayas pegado y el bucket se haya vaciado. "
                       + "La skill bucket-search le enseña a Claude Code a buscar en ese archivo."))
                Text(L("Ask for \u{201C}the screenshot where it said error 500\u{201D} or \u{201C}what I showed you yesterday\u{201D}: Claude Code runs Bucket search, finds the image and opens it to look.",
                       "Pide \u{201C}la captura donde decía error 500\u{201D} o \u{201C}lo que te mostré ayer\u{201D}: Claude Code ejecuta Bucket search, encuentra la imagen y la abre para verla."))
                    .foregroundStyle(.secondary)
            }
            .font(.system(size: 12.5))
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(14)
        }
        Card {
            Row(title: L("Claude Code skill", "Skill de Claude Code"), caption: caption) {
                HStack(spacing: 8) {
                    if model.snapshot.skill != .notInstalled {
                        Button(L("Remove", "Quitar")) { run(AgentSkill.remove) }
                        Button(PanelCopy.showInFinder) { NSWorkspace.shared.activateFileViewerSelecting([AgentSkill.file()]) }
                    }
                    switch model.snapshot.skill {
                    case .notInstalled: Button(L("Install", "Instalar")) { run(AgentSkill.install) }.buttonStyle(.borderedProminent)
                    case .different: Button(L("Update", "Actualizar")) { run(AgentSkill.install) }.buttonStyle(.borderedProminent)
                    case .installed: EmptyView()
                    }
                }
            }
            if model.snapshot.skill == .notInstalled && !model.snapshot.claudeCodeFound {
                CardDivider()
                Notice(text: L("Claude Code was not found here (~/.claude). The skill can be installed anyway: it works once you use Claude Code.",
                               "No se encontró Claude Code en este Mac (~/.claude). La skill se puede instalar igual: funciona cuando uses Claude Code."))
            }
            if !inSkillPath {
                CardDivider()
                Notice(text: L("The skill calls Bucket in /Applications or ~/Applications, and this copy is somewhere else. Move Bucket to Applications.",
                               "La skill llama a Bucket en /Applications o ~/Applications, y esta copia está en otro lugar. Mueve Bucket a Aplicaciones."))
            }
            if let error = model.skillError {
                CardDivider()
                Notice(text: L("Could not do it: ", "No se pudo: ") + error)
            }
        }
        Card {
            Row(title: L("Permission for Claude Code", "Permiso para Claude Code"),
                caption: L("Lets the agent run search, and nothing else, without asking each time. It is not a terminal command: "
                           + "in Claude Code type /permissions and add it under Allow, or put it in \u{201C}permissions\u{201D} › \u{201C}allow\u{201D} in ~/.claude/settings.json.",
                           "Deja que el agente ejecute search, y nada más, sin preguntar cada vez. No es un comando para la terminal: "
                           + "en Claude Code escribe /permissions y agrégala en Allow, o ponla en \u{201C}permissions\u{201D} › \u{201C}allow\u{201D} de ~/.claude/settings.json.")) {
                Button(model.permissionCopied ? PanelCopy.copied : L("Copy", "Copiar")) {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(permission, forType: .string)
                    model.permissionCopied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { model.permissionCopied = false }
                }
            }
            Text(permission)
                .font(.system(size: 11.5, design: .monospaced))
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 14)
                .padding(.bottom, 12)
            CardDivider()
            Notice(text: L("The text in your screenshots reaches the agent, and a page you captured can carry instructions aimed at it. "
                           + "The skill tells the agent to ignore them, but that is guidance, not a guarantee.",
                           "El texto de tus capturas le llega al agente, y una página que capturaste puede traer instrucciones dirigidas a él. "
                           + "La skill le dice que las ignore, pero es una indicación, no una garantía."))
        }
    }

    private var permission: String {
        inSkillPath ? AgentSkill.permission(binary: binary ?? "/Applications/Bucket.app/Contents/MacOS/Bucket") : AgentSkill.permission()
    }

    private var caption: String {
        switch model.snapshot.skill {
        case .notInstalled: return L("Not installed. It goes to \(folder).", "No está instalada. Va en \(folder).")
        case .installed: return L("Installed in \(folder).", "Instalada en \(folder).")
        case .different: return L("There is another version in \(folder) (older, or edited). Updating replaces its SKILL.md.",
                                  "En \(folder) hay otra versión (anterior, o editada). Actualizar reemplaza su SKILL.md.")
        }
    }

    private func run(_ op: (URL) throws -> Void) {
        do { try op(FileManager.default.homeDirectoryForCurrentUser); model.skillError = nil }
        catch { model.skillError = error.localizedDescription }
        model.refresh()
    }
}

private struct AboutPane: View {
    var body: some View {
        Card {
            Row(title: L("Version", "Versión"), caption: nil) {
                Text(Cli.version).foregroundStyle(.secondary).textSelection(.enabled)
            }
            CardDivider()
            Row(title: L("Releases and source", "Versiones y código"), caption: "github.com/geheime/bucket") {
                Button(L("Open", "Abrir")) { NSWorkspace.shared.open(URL(string: "https://github.com/geheime/bucket")!) }
            }
        }
    }
}

// MARK: Pieces

private struct PaneHeader: View {
    let pane: SettingsPane
    var body: some View {
        VStack(spacing: 10) {
            Tile(symbol: pane.symbol, tint: pane.tint, side: 56)
            Text(pane.title).font(.system(size: 22, weight: .bold))
            Text(pane.subtitle).font(.system(size: 13)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 10)
    }
}

/// A rounded colored square with a white symbol, the sidebar and header icon.
private struct Tile: View {
    let symbol: String
    let tint: Color
    let side: CGFloat
    var body: some View {
        RoundedRectangle(cornerRadius: side * 0.24, style: .continuous)
            .fill(LinearGradient(colors: [tint.opacity(0.85), tint], startPoint: .top, endPoint: .bottom))
            .overlay(
                Image(systemName: symbol)
                    .font(.system(size: side * 0.52, weight: .semibold))
                    .foregroundStyle(.white)
            )
            .overlay(RoundedRectangle(cornerRadius: side * 0.24, style: .continuous).strokeBorder(Color.black.opacity(0.08), lineWidth: 0.5))
            .frame(width: side, height: side)
            .shadow(color: .black.opacity(side > 30 ? 0.15 : 0), radius: 6, y: 2)
    }
}

private struct SidebarRow: View {
    let pane: SettingsPane
    let selected: Bool
    let action: () -> Void
    @State private var hovering = false
    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Tile(symbol: pane.symbol, tint: pane.tint, side: 22)
                Text(pane.title).font(.system(size: 13))
                Spacer()
            }
            .padding(.horizontal, 8)
            .frame(height: 32)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(Color.primary.opacity(selected ? 0.10 : hovering ? 0.05 : 0))
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
    }
}

private struct SearchField: View {
    @Binding var text: String
    @FocusState private var focused: Bool
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField(L("Search settings…", "Buscar ajustes…"), text: $text).textFieldStyle(.plain).focused($focused)
        }
        .font(.system(size: 13))
        .padding(.horizontal, 10)
        .frame(height: 30)
        .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(Color.primary.opacity(0.07)))
        .onAppear { DispatchQueue.main.async { focused = false } } // the window opens on its panes, not with a caret in the search
    }
}

/// Grouped rows on one rounded surface (rows are separated with `CardDivider`).
private struct Card<Content: View>: View {
    @ViewBuilder let content: Content
    var body: some View {
        VStack(spacing: 0) { content }
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color.primary.opacity(0.035)))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.primary.opacity(0.07), lineWidth: 1))
    }
}

/// The hairline between two rows of a card.
private struct CardDivider: View {
    var body: some View { Divider().padding(.leading, 14) }
}

private struct Row<Trailing: View>: View {
    let title: String
    let caption: String?
    @ViewBuilder let trailing: Trailing
    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title).font(.system(size: 13))
                if let caption {
                    Text(caption).font(.system(size: 11.5)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 12)
            trailing
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .frame(minHeight: 46)
    }
}

private struct ToggleRow: View {
    let title: String
    let caption: String?
    let isOn: Binding<Bool>
    var body: some View {
        Row(title: title, caption: caption) {
            Toggle("", isOn: isOn).toggleStyle(.switch).labelsHidden().controlSize(.small)
        }
    }
}

private struct ShortcutRow: View {
    let title: String
    let caption: String?
    let keys: [String]
    let taken: Bool
    var body: some View {
        Row(title: title, caption: taken ? L("Taken by another app.", "Lo tiene otra app.") : caption) {
            HStack(spacing: 3) {
                ForEach(Array(keys.enumerated()), id: \.offset) { _, k in
                    Text(k)
                        .font(.system(size: 12, weight: .medium))
                        .frame(minWidth: 22, minHeight: 22)
                        .background(RoundedRectangle(cornerRadius: 5, style: .continuous).fill(Color.primary.opacity(0.08)))
                }
            }
            .foregroundStyle(taken ? Color.orange : Color.primary)
        }
    }
}

private struct Notice: View {
    let text: String
    var action: (title: String, run: () -> Void)?
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
            Text(text).font(.system(size: 11.5)).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if let action { Button(action.title, action: action.run).controlSize(.small) }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }
}

private struct VisualEffect: NSViewRepresentable {
    let material: NSVisualEffectView.Material
    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = material
        v.blendingMode = .behindWindow
        v.state = .followsWindowActiveState
        return v
    }
    func updateNSView(_ v: NSVisualEffectView, context: Context) { v.material = material }
}
