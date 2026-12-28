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
