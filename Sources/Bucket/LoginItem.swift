import Foundation
import OSLog
import ServiceManagement

/// "Open at login": Bucket registered as the user's login item through ServiceManagement (no helper app, no launch agent
/// plist of our own). macOS shows it in System Settings › General › Login Items, where it can also be turned off.
/// Off by default: Bucket never adds itself.
enum LoginItem {
    enum State: Equatable {
        case off, on
        /// Registered, but the user (or an MDM profile) has to allow it in Login Items.
        case needsApproval
        /// Not running from an .app bundle (`swift run`, a bare binary): there is nothing to register.
        case unavailable
    }

    static var state: State {
        guard Bundle.main.bundleURL.pathExtension == "app" else { return .unavailable }
        switch SMAppService.mainApp.status {
        case .enabled: return .on
        case .requiresApproval: return .needsApproval
        case .notRegistered, .notFound: return .off
        @unknown default: return .off
        }
    }

    /// nil when it worked; otherwise what macOS said.
    @discardableResult
    static func set(_ on: Bool) -> String? {
        guard state != .unavailable else { return nil }
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            return nil
        } catch {
            Logger(subsystem: "studio.bast.bucket", category: "login").error("login item \(on ? "register" : "unregister", privacy: .public) failed: \(error.localizedDescription, privacy: .public)")
            return error.localizedDescription
        }
    }

    static func openSystemSettings() { SMAppService.openSystemSettingsLoginItems() }
}
