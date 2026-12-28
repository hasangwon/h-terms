//
//  WelcomeWindow.swift
//  iTerm2SharedARC
//
//  Shown once, the first time the app is opened, and from the Help menu.
//

import AppKit
import SwiftUI

final class WelcomeWindowController: InfoWindowController {
    static let shared = WelcomeWindowController()

    // NoSync: a record of what was shown is not a setting.
    private static let shownKey = "NoSyncLauncherWelcomeShown"
    /// Long enough for the first terminal window to open, so it doesn’t cover this one.
    private static let firstLaunchDelay: TimeInterval = 1

    private init() {
        let title = LauncherStrings.welcome(ForkIdentity.name)
        var close: () -> Void = {}
        super.init(title: title, content: WelcomeView(title: title, close: { close() }))
        close = { [weak self] in self?.close() }
    }

    required init?(coder: NSCoder) {
        it_fatalError("init(coder:) has not been implemented")
    }

    static func showOnFirstLaunch() {
        let userDefaults = iTermUserDefaults.userDefaults()
        // The versions used so far include this one, so a second one means an update.
        guard !userDefaults.bool(forKey: shownKey),
              (iTermPreferences.allAppVersionsUsedOnThisMachine()?.count ?? 0) <= 1,
              !TestHostIsolation.isTestHost(environment: ProcessInfo.processInfo.environment) else {
            return
        }
        userDefaults.set(true, forKey: shownKey)
        DispatchQueue.main.asyncAfter(deadline: .now() + firstLaunchDelay) {
            shared.show()
        }
    }
}

private struct WelcomeView: View {
    let title: String
    let close: () -> Void
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: 28) {
            AppTitle(title: title)
            VStack(alignment: .leading, spacing: 16) {
                feature("sidebar.left", LauncherStrings.featureTabs, LauncherStrings.featureTabsDetail)
                feature("play.square", LauncherStrings.featureItems, LauncherStrings.featureItemsDetail)
                feature("checkmark.circle", LauncherStrings.featureStatus, LauncherStrings.featureStatusDetail)
            }
            HStack(spacing: 10) {
                Button(LauncherStrings.guide) { openURL(ForkLinks.guide) }
                Button(LauncherStrings.addItem) {
                    close()
                    LaunchItemEditorWindowController.shared.showAddingItem()
                }
                Button(LauncherStrings.getStarted, action: close)
                    .keyboardShortcut(.defaultAction)
            }
            .controlSize(.large)
        }
        .padding(.horizontal, 48)
        .padding(.top, 40)
        .padding(.bottom, 32)
        .fixedSize()
    }

    private func feature(_ symbolName: String, _ title: String, _ detail: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: symbolName)
                .font(.system(size: 22))
                .foregroundColor(.accentColor)
                .frame(width: 32)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).fontWeight(.semibold)
                Text(detail).foregroundColor(.secondary)
            }
        }
    }
}
