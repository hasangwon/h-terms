//
//  ProblemReporter.swift
//  iTerm2SharedARC
//
//  Opens a GitHub issue with the facts filled in. Nothing is sent from here: the
//  person sees what is in the issue and decides whether to submit it.
//

import AppKit
import SwiftUI

@objc(iTermForkProblemReporter)
final class ProblemReporter: NSObject {
    // NoSync: a record of what was shown is not a setting.
    private static let lastCrashKey = "NoSyncLauncherLastReportedCrash"
    private static var crashNotice: InfoWindowController?

    static func report(crash: CrashReport? = nil) {
        let system = ProcessInfo.processInfo.operatingSystemVersion
        var fields = [
            "template": "bug_report.yml",
            "version": "\(ForkIdentity.version) (\(ForkIdentity.build))",
            "macos": "\(system.majorVersion).\(system.minorVersion).\(system.patchVersion)"
        ]
        fields["crash"] = crash?.summary
        NSWorkspace.shared.open(ForkLinks.newIssue(fields))
    }

    /// Offers to report the newest crash that has not been offered before.
    @objc static func checkForCrash() {
        guard let bundleID = Bundle.main.bundleIdentifier,
              let executable = Bundle.main.executableURL?.lastPathComponent else {
            return
        }
        let userDefaults = iTermUserDefaults.userDefaults()
        let lastCrash = userDefaults.object(forKey: lastCrashKey) as? Date ?? .distantPast
        DispatchQueue.global(qos: .utility).async {
            guard let crash = CrashReport.newest(executable: executable, bundleID: bundleID, after: lastCrash) else {
                return
            }
            DispatchQueue.main.async {
                userDefaults.set(crash.date, forKey: lastCrashKey)
                show(crash)
            }
        }
    }

    private static func show(_ crash: CrashReport) {
        let close: () -> Void = { crashNotice?.close() }
        let notice = InfoWindowController(title: LauncherStrings.crashTitle, content: CrashNoticeView(close: close) {
            close()
            report(crash: crash)
        })
        crashNotice = notice
        // Not key, so typing meant for the terminal can’t press a button.
        notice.window?.center()
        notice.window?.orderFront(nil)
    }
}

private struct CrashNoticeView: View {
    let close: () -> Void
    let report: () -> Void

    var body: some View {
        VStack(spacing: 14) {
            Text(LauncherStrings.crashTitle)
                .font(.headline)
            Text(LauncherStrings.crashDetail)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            HStack(spacing: 10) {
                Button(LauncherStrings.close, action: close)
                Button(LauncherStrings.reportProblem, action: report)
                    .keyboardShortcut(.defaultAction)
            }
            .padding(.top, 6)
        }
        .padding(28)
        .padding(.top, 8)
        .frame(width: 380)
        .fixedSize()
    }
}

/// A crash report that macOS saved: one line of JSON about the app, then JSON about the crash.
struct CrashReport {
    let date: Date
    /// What went wrong and in which functions. It leaves out paths, which have
    /// the person’s name in them.
    let summary: String

    private static let frameCount = 15

    static func newest(executable: String, bundleID: String, after lastDate: Date) -> CrashReport? {
        let folder = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Logs/DiagnosticReports")
        let files = (try? FileManager.default.contentsOfDirectory(at: folder,
                                                                  includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        // iTerm2 has the same executable name, so the name alone doesn’t say whose crash it is.
        return files
            .filter { $0.pathExtension == "ips" && $0.lastPathComponent.hasPrefix(executable + "-") }
            .compactMap { url -> (URL, Date)? in
                guard let date = try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate,
                      date > lastDate else {
                    return nil
                }
                return (url, date)
            }
            .sorted { $0.1 > $1.1 }
            .lazy
            .compactMap { CrashReport(url: $0.0, date: $0.1, bundleID: bundleID) }
            .first
    }

    private init?(url: URL, date: Date, bundleID: String) {
        guard let text = try? String(contentsOf: url, encoding: .utf8) else {
            return nil
        }
        self.init(text: text, date: date, bundleID: bundleID)
    }

    init?(text: String, date: Date, bundleID: String) {
        let parts = text.split(separator: "\n", maxSplits: 1)
        guard parts.count == 2,
              let header = Self.object(parts[0]), header["bundleID"] as? String == bundleID,
              let body = Self.object(parts[1]) else {
            return nil
        }
        self.date = date
        summary = ([header["app_version"] as? String, Self.reason(body)].compactMap { $0 } + Self.frames(body))
            .joined(separator: "\n")
    }

    private static func object(_ json: Substring) -> [String: Any]? {
        return try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any]
    }

    private static func reason(_ body: [String: Any]) -> String? {
        let exception = body["exception"] as? [String: Any]
        let termination = body["termination"] as? [String: Any]
        let parts = [exception?["type"], exception?["signal"], termination?["indicator"]].compactMap { $0 as? String }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private static func frames(_ body: [String: Any]) -> [String] {
        let threads = body["threads"] as? [[String: Any]] ?? []
        let images = body["usedImages"] as? [[String: Any]] ?? []
        let crashed = threads.first { $0["triggered"] as? Bool == true }
        return (crashed?["frames"] as? [[String: Any]] ?? []).prefix(frameCount).map { frame in
            let index = frame["imageIndex"] as? Int ?? -1
            let image = images.indices.contains(index) ? images[index]["name"] as? String : nil
            let symbol = frame["symbol"] as? String ?? "+\(frame["imageOffset"] as? Int ?? 0)"
            return "\(image ?? "?")  \(symbol)"
        }
    }
}
