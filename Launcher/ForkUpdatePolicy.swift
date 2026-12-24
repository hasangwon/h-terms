//
//  ForkUpdatePolicy.swift
//  iTerm2SharedARC
//
//  This build adds code to iTerm2, so installing an official update over it
//  would remove that code. It still checks the official appcast, but only to say
//  that there is a new version to merge.
//

import Foundation
import Sparkle

extension SoftwareUpdater {
    // NoSync: a record of what was shown is not a setting.
    private static let notifiedVersionKey = "NoSyncLauncherNotifiedUpstreamVersion"

    /// Sparkle calls this before it shows or downloads an update. Throwing stops
    /// it; for a check the user asked for, Sparkle shows the error's description.
    @objc(updater:shouldProceedWithUpdate:updateCheck:error:)
    func updater(_ updater: SPUUpdater,
                 shouldProceedWithUpdate item: SUAppcastItem,
                 updateCheck: SPUUpdateCheck) throws {
        let version = item.displayVersionString
        let message = LauncherStrings.upstreamUpdateAvailable(version)
        let userDefaults = iTermUserDefaults.userDefaults()
        if updateCheck != .updates, userDefaults.string(forKey: Self.notifiedVersionKey) != version {
            userDefaults.set(version, forKey: Self.notifiedVersionKey)
            iTermNotificationController.sharedInstance()?.notify(message)
        }
        throw NSError(domain: "com.iterm2.launcher.fork-update",
                      code: 1,
                      userInfo: [NSLocalizedDescriptionKey: message])
    }
}
