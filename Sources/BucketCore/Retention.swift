import Foundation
import OSLog

/// How long the archive keeps a capture. Never (the default) keeps everything, as before; otherwise a capture older than
/// that is deleted from `~/Bucket` for good: its PNG, its sidecar with the text, its original, and for a recording the
/// .mov and the frames.
public enum Retention: Int, CaseIterable {
    case oneWeek = 7, tenDays = 10, twoWeeks = 14, threeWeeks = 21, oneMonth = 30, oneYear = 365, never = 0

    public static let key = "retentionDays"
    public static let standard = Retention.never

    public var days: Int? { self == .never ? nil : rawValue }

    public var title: String {
        switch self {
        case .oneWeek: return L("1 week", "1 semana")
        case .tenDays: return L("10 days", "10 días")
        case .twoWeeks: return L("2 weeks", "2 semanas")
        case .threeWeeks: return L("3 weeks", "3 semanas")
        case .oneMonth: return L("1 month", "1 mes")
        case .oneYear: return L("1 year", "1 año")
        case .never: return L("Never", "Nunca")
        }
    }

    public static func current(in defaults: UserDefaults = .standard) -> Retention {
        guard let v = defaults.object(forKey: key) as? Int, let r = Retention(rawValue: v) else { return standard }
        return r
    }

    public static func set(_ r: Retention, in defaults: UserDefaults = .standard) { defaults.set(r.rawValue, forKey: key) }
}

/// Deletes what the retention says has expired. It works from names, not from the sidecars: everything Bucket writes for
/// a capture is named after its id (`<id>.png`, `<id>.json`, `<id>.mov`, `<id>/`, `<id>_t…`), and the id starts with the
/// moment it was taken. So it only ever touches entries whose name starts with a well-formed id, inside
/// `<root>/yyyy-MM-dd/` and `<root>/originals/yyyy-MM-dd/` folders that are real folders (never a symlink). Anything else
/// in the archive stays. A day folder left empty goes too.
public enum ArchiveSweep {
    /// What a sweep found (dry run) or deleted. `protected` ids (the bucket and the last batch) are never in it.
    public struct Report: Equatable {
        public var ids: Set<String> = []
        public var entries = 0
        public var folders = 0
    }

    private static let log = Logger(subsystem: "studio.bast.bucket", category: "retention")
    /// One sweep at a time (launch, the timer and a change in Settings may meet).
    private static let queue = DispatchQueue(label: "studio.bast.bucket.retention", qos: .utility)

    /// Ids older than `days` before `now`. `days == nil` (Never): none. `protected`: what is in the bucket or in the last
    /// batch, never deleted however old (it is about to be pasted or re-copied).
    public static func expired(in library: Library, days: Int?, now: Date = Date(), protected: Set<String> = []) -> Set<String> {
        sweep(library: library, days: days, now: now, protected: protected, dryRun: true).ids
    }

    /// Runs `sweep` on the retention queue and calls back on main with the report.
    public static func run(library: Library, days: Int?, protected: Set<String>, completion: ((Report) -> Void)? = nil) {
        queue.async {
            let report = sweep(library: library, days: days, protected: protected)
            DispatchQueue.main.async { completion?(report) }
        }
    }

    @discardableResult
    public static func sweep(library: Library, days: Int?, now: Date = Date(), protected: Set<String> = [], dryRun: Bool = false) -> Report {
        var report = Report()
        guard let days, days > 0 else { return report }
        let cutoff = now.addingTimeInterval(-Double(days) * 86_400)
        let fm = FileManager.default
        for base in [library.root, library.root.appendingPathComponent("originals")] {
            guard isRealFolder(base), let dayNames = try? fm.contentsOfDirectory(atPath: base.path) else { continue }
            for day in dayNames.sorted() where isDayName(day) {
                let dayDir = base.appendingPathComponent(day)
                // A whole day newer than the cutoff has nothing to expire.
                guard isRealFolder(dayDir), let dayStart = dayFormatter.date(from: day), dayStart < cutoff,
                      let names = try? fm.contentsOfDirectory(atPath: dayDir.path) else { continue }
                var removedHere = 0
                for name in names {
                    guard let id = idPrefix(of: name), !protected.contains(id),
                          let taken = stampFormatter.date(from: String(id.prefix(19))), taken < cutoff else { continue }
                    report.ids.insert(id)
                    if dryRun { continue }
                    do {
                        try fm.removeItem(at: dayDir.appendingPathComponent(name)) // a symlink is removed as a link
                        report.entries += 1; removedHere += 1
                    } catch {
                        log.error("could not delete \(name, privacy: .public): \(error.localizedDescription, privacy: .public)")
                    }
                }
                if !dryRun, removedHere > 0, let rest = try? fm.contentsOfDirectory(atPath: dayDir.path),
                   rest.allSatisfy({ $0 == ".DS_Store" }) {
                    if (try? fm.removeItem(at: dayDir)) != nil { report.folders += 1 }
                }
            }
        }
        if !dryRun && !report.ids.isEmpty {
            log.notice("retention \(days, privacy: .public) days: deleted \(report.ids.count, privacy: .public) captures (\(report.entries, privacy: .public) files and folders)")
        }
        return report
    }

    /// `2026-10-24_15-30-12_ab12` from `2026-10-24_15-30-12_ab12.png`, `…_ab12`, `…_ab12_t003.5s.png`; nil for anything else.
    public static func idPrefix(of name: String) -> String? {
        guard name.count >= 24 else { return nil }
        let id = String(name.prefix(24))
        guard Library.isID(id) else { return nil }
        let rest = name.dropFirst(24)
        return rest.isEmpty || rest.first == "." || rest.first == "_" ? id : nil
    }

    static func isDayName(_ s: String) -> Bool { s.count == 10 && dayFormatter.date(from: s) != nil }

    static func isRealFolder(_ url: URL) -> Bool {
        guard let v = try? url.resourceValues(forKeys: [.isDirectoryKey, .isSymbolicLinkKey]) else { return false }
        return v.isDirectory == true && v.isSymbolicLink != true
    }

    private static let dayFormatter: DateFormatter = formatter("yyyy-MM-dd")
    private static let stampFormatter: DateFormatter = formatter("yyyy-MM-dd_HH-mm-ss")
    private static func formatter(_ format: String) -> DateFormatter {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = format
        f.isLenient = false
        return f
    }
}
