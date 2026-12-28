//
//  ForkApp.swift
//  iTerm2SharedARC
//
//  Where the app delegate hands over to the code added to iTerm2.
//

import AppKit

@objc(iTermForkApp)
final class ForkApp: NSObject {
    @objc static func applicationDidFinishLaunching() {
        LauncherMainMenu.install()
        HelpMenu.install()
        WelcomeWindowController.showOnFirstLaunch()
    }

    @objc static func showAbout() {
        AboutWindowController.shared.show()
    }

    @objc static func showHelp() {
        NSWorkspace.shared.open(ForkLinks.guide)
    }
}
