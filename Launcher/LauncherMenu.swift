//
//  LauncherMenu.swift
//  iTerm2SharedARC
//
//  The launcher's menu. It is built each time it opens, so nothing has to be
//  kept in step with the store while it is closed.
//

import AppKit

final class LauncherMenu: NSObject, NSMenuDelegate {
    /// The window to open tabs in, if any. Items look it up when they are picked
    /// rather than holding it, because a menu bar menu keeps its items after it closes.
    private let window: () -> PseudoTerminal?

    init(window: @escaping () -> PseudoTerminal?) {
        self.window = window
        super.init()
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        populate(menu)
    }

    func populate(_ menu: NSMenu) {
        menu.removeAllItems()
        let store = LaunchItemStore.shared
        menu.addItem(actionItem(LauncherStrings.newTerminal, symbolName: SFSymbol.terminal.rawValue) {
            Launcher.openTerminal(in: $0)
        })
        let folderItem = NSMenuItem(title: LauncherStrings.openInFolder, action: nil, keyEquivalent: "")
        folderItem.image = Self.image(SFSymbol.folder.rawValue)
        folderItem.submenu = folderMenu(recentFolders: store.recentFolders) {
            Launcher.openTerminal(folder: $0, in: $1)
        }
        menu.addItem(folderItem)
        menu.addItem(.separator())
        for item in store.items {
            menu.addItem(menuItem(for: item, recentFolders: store.recentFolders))
        }
        if !store.items.isEmpty {
            menu.addItem(.separator())
        }
        menu.addItem(ActionMenuItem(LauncherStrings.addItem, symbolName: nil) {
            LaunchItemEditorWindowController.shared.showAddingItem()
        })
        if !store.items.isEmpty {
            menu.addItem(ActionMenuItem(LauncherStrings.editItems, symbolName: nil) {
                LaunchItemEditorWindowController.shared.show()
            })
        }
    }

    // MARK: - Items

    private func menuItem(for item: LaunchItem, recentFolders: [String]) -> NSMenuItem {
        let title = item.displayName
        guard item.folderMode == .ask else {
            guard !item.variants.isEmpty else {
                return actionItem(title, symbolName: item.symbolName) {
                    Launcher.launch(item, in: $0)
                }
            }
            let submenu = NSMenu()
            submenu.addItem(actionItem(LauncherStrings.start, symbolName: nil) {
                Launcher.launch(item, in: $0)
            })
            for variant in item.variants {
                submenu.addItem(actionItem(variant.name, symbolName: nil) {
                    Launcher.launch(item, variant: variant, in: $0)
                })
            }
            return submenuItem(title, symbolName: item.symbolName, submenu: submenu)
        }

        if recentFolders.isEmpty && item.variants.isEmpty {
            // The submenu would only have “Choose Folder…”, so go straight there.
            return actionItem(title + "…", symbolName: item.symbolName) {
                Launcher.launch(item, in: $0)
            }
        }
        let submenu = folderMenu(recentFolders: recentFolders) {
            Launcher.launch(item, folder: $0, in: $1)
        }
        if !item.variants.isEmpty {
            submenu.addItem(.separator())
            for variant in item.variants {
                submenu.addItem(submenuItem(variant.name,
                                            symbolName: nil,
                                            submenu: folderMenu(recentFolders: recentFolders) {
                    Launcher.launch(item, variant: variant, folder: $0, in: $1)
                }))
            }
        }
        return submenuItem(title, symbolName: item.symbolName, submenu: submenu)
    }

    private func actionItem(_ title: String,
                            symbolName: String?,
                            handler: @escaping (PseudoTerminal?) -> Void) -> NSMenuItem {
        return ActionMenuItem(title, symbolName: symbolName) { [window] in
            handler(window())
        }
    }

    private func submenuItem(_ title: String, symbolName: String?, submenu: NSMenu) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.image = symbolName.flatMap { Self.image($0) }
        item.submenu = submenu
        return item
    }

    /// “Choose Folder…” (nil), then the recent ones.
    private func folderMenu(recentFolders: [String], open: @escaping (String?, PseudoTerminal?) -> Void) -> NSMenu {
        let menu = NSMenu()
        menu.addItem(actionItem(LauncherStrings.chooseFolder, symbolName: nil) {
            open(nil, $0)
        })
        guard !recentFolders.isEmpty else {
            return menu
        }
        menu.addItem(.separator())
        let names = recentFolders.map { ($0 as NSString).lastPathComponent }
        for (path, name) in zip(recentFolders, names) {
            // Two folders with the same name need their paths to tell them apart.
            let isAmbiguous = names.filter { $0 == name }.count > 1
            let item = actionItem(isAmbiguous ? (path as NSString).abbreviatingWithTildeInPath : name,
                                  symbolName: SFSymbol.folder.rawValue) {
                open(path, $0)
            }
            item.toolTip = (path as NSString).abbreviatingWithTildeInPath
            menu.addItem(item)
        }
        return menu
    }

    private static func image(_ symbolName: String) -> NSImage? {
        return NSImage(systemSymbolName: symbolName, accessibilityDescription: nil)
    }
}

final class ActionMenuItem: NSMenuItem {
    private let handler: () -> Void

    init(_ title: String, symbolName: String?, handler: @escaping () -> Void) {
        self.handler = handler
        super.init(title: title, action: #selector(run(_:)), keyEquivalent: "")
        target = self
        image = symbolName.flatMap { NSImage(systemSymbolName: $0, accessibilityDescription: nil) }
    }

    required init(coder: NSCoder) {
        it_fatalError("init(coder:) has not been implemented")
    }

    @objc private func run(_ sender: Any?) {
        handler()
    }
}

/// Puts the same menu in the menu bar, so launch items work without a vertical
/// tab bar and can be given shortcuts in System Settings.
@objc(iTermLauncherMainMenu)
final class LauncherMainMenu: NSObject {
    private static let menuBuilder = LauncherMenu(window: { iTermController.sharedInstance()?.currentTerminal })

    /// Adds it after New Tab, wherever that is.
    @objc static func install() {
        let newTab = #selector(iTermApplicationDelegate.newSession(_:))
        for menu in (NSApp.mainMenu?.items ?? []).compactMap({ $0.submenu }) {
            guard let index = menu.items.firstIndex(where: { $0.action == newTab }) else {
                continue
            }
            let submenu = NSMenu(title: LauncherStrings.launcher)
            submenu.delegate = menuBuilder
            let item = NSMenuItem(title: LauncherStrings.launcher, action: nil, keyEquivalent: "")
            item.submenu = submenu
            menu.insertItem(item, at: index + 1)
            return
        }
        DLog("No menu has New Tab")
    }
}
