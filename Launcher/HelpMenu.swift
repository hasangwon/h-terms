//
//  HelpMenu.swift
//  iTerm2SharedARC
//
//  Adds this build’s own pages to iTerm2’s Help menu.
//

import AppKit

enum HelpMenu {
    /// Adds them after the Help item, wherever that is.
    static func install() {
        let help = #selector(NSApplication.showHelp(_:))
        for menu in (NSApp.mainMenu?.items ?? []).compactMap({ $0.submenu }) {
            guard let index = menu.items.firstIndex(where: { $0.action == help }) else {
                continue
            }
            let items = [
                ActionMenuItem(LauncherStrings.welcome(ForkIdentity.name), symbolName: nil) {
                    WelcomeWindowController.shared.show()
                },
                link(LauncherStrings.whatsNew, ForkLinks.changelog),
                .separator(),
                ActionMenuItem(LauncherStrings.reportProblem, symbolName: nil) {
                    ProblemReporter.report()
                },
                link("GitHub", ForkLinks.repository),
                .separator(),
                link(LauncherStrings.upstreamManual, ForkLinks.upstreamManual)
            ]
            for (offset, item) in items.enumerated() {
                menu.insertItem(item, at: index + 1 + offset)
            }
            return
        }
        DLog("No menu has Help")
    }

    private static func link(_ title: String, _ url: URL) -> NSMenuItem {
        return ActionMenuItem(title, symbolName: nil) {
            NSWorkspace.shared.open(url)
        }
    }
}
