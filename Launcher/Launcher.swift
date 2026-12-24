//
//  Launcher.swift
//  iTerm2SharedARC
//
//  Opens tabs for the launcher bar and menus. Tabs are ordinary sessions of the
//  default profile: the command is typed into the user's own shell, so its
//  startup files apply, job control works, and the shell is still there when
//  the command ends.
//

import AppKit

enum Launcher {
    private struct Request {
        var folder: String
        var commandLine = ""
        var environment = [String: String]()
        var groupName = ""
        var color: NSColor?
    }

    // MARK: - Entry points
    // Each opens a tab in the window it is given, or a new window if there is none.

    /// Like Shell > New Tab except that the tab never joins the current tab's
    /// group: the button that does this is under the whole list, not in a group.
    static func openTerminal(in window: PseudoTerminal?) {
        window?.window?.makeKeyAndOrderFront(nil)
        iTermController.sharedInstance()?.newSession(nil, possiblyTmux: true, index: nil, didMakeSession: nil)
    }

    /// A nil folder asks for one.
    static func openTerminal(folder: String?, in window: PseudoTerminal?) {
        resolveFolder(folder, prompt: LauncherStrings.openTerminalPrompt, in: window) { folder in
            open(Request(folder: folder), in: window)
        }
    }

    /// A nil folder means the one the item says to use, which may be to ask.
    static func launch(_ item: LaunchItem,
                       variant: LaunchItem.Variant? = nil,
                       folder: String? = nil,
                       in window: PseudoTerminal?) {
        let chosen: String?
        switch item.folderMode {
        case .ask:
            chosen = folder
        case .fixed:
            chosen = folder ?? (item.folderPath as NSString).expandingTildeInPath
        case .home:
            chosen = folder ?? NSHomeDirectory()
        }
        resolveFolder(chosen, prompt: LauncherStrings.launchPrompt(item.name), in: window) { folder in
            open(Request(folder: folder,
                         commandLine: item.commandLine(variant: variant),
                         environment: item.environmentDictionary,
                         groupName: item.groupName.trimmingCharacters(in: .whitespaces),
                         color: item.tabColorHex.isEmpty ? nil : NSColor(fromHexString: item.tabColorHex)),
                 in: window)
        }
    }

    // MARK: - Folders

    private static func resolveFolder(_ folder: String?,
                                      prompt: String,
                                      in window: PseudoTerminal?,
                                      completion: @escaping (String) -> Void) {
        if let folder {
            var isDirectory = ObjCBool(false)
            if FileManager.default.fileExists(atPath: folder, isDirectory: &isDirectory), isDirectory.boolValue {
                if LaunchItemStore.shared.recentFolders.contains(folder) {
                    LaunchItemStore.shared.noteRecentFolder(folder)
                }
                completion(folder)
                return
            }
            // It was moved or deleted. Ask instead of opening a tab somewhere else.
            RLog("Launcher folder is missing")
            LaunchItemStore.shared.forgetRecentFolder(folder)
        }
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.message = prompt
        panel.prompt = LauncherStrings.openButton
        if let recent = LaunchItemStore.shared.recentFolders.first {
            panel.directoryURL = URL(fileURLWithPath: recent).deletingLastPathComponent()
        }
        let finish = { (response: NSApplication.ModalResponse) in
            guard response == .OK, let url = panel.url else {
                return
            }
            LaunchItemStore.shared.noteRecentFolder(url.path)
            completion(url.path)
        }
        if let parent = window?.window {
            panel.beginSheetModal(for: parent, completionHandler: finish)
        } else {
            panel.begin(completionHandler: finish)
        }
    }

    // MARK: - Tabs

    private static func open(_ request: Request, in window: PseudoTerminal?) {
        guard var profile = ProfileModel.sharedInstance()?.defaultProfile() else {
            RLog("No default profile to launch with")
            return
        }
        profile[KEY_CUSTOM_DIRECTORY] = kProfilePreferenceInitialDirectoryCustomValue
        // The setting is an interpolated string but the path is literal.
        profile[KEY_WORKING_DIRECTORY] = iTermExpressionParser.directory(forLiteralPath: request.folder)

        // The session launcher makes a window if there isn't one and brings it forward.
        let launcher = iTermSessionLauncher(profile: profile, windowController: window)
        launcher.makeSession = { profile, window, completion in
            createTab(request, profile: profile, in: window, didMakeSession: completion)
        }
        launcher.launch(completion: nil)
    }

    private static func createTab(_ request: Request,
                                  profile: [AnyHashable: Any],
                                  in window: PseudoTerminal,
                                  didMakeSession: @escaping (PTYSession?) -> Void) {
        let groupID = existingGroupID(named: request.groupName, in: window)
        window.asyncCreateTab(withProfile: profile,
                              withCommand: nil,
                              environment: request.environment,
                              tabIndex: groupID.flatMap { indexAfterGroup($0, in: window) },
                              didMakeSession: { [weak window] session in
            if let session, let window {
                place(session, groupID: groupID, request: request, in: window)
            }
            didMakeSession(session)
        }, completion: { session, ok in
            guard ok, let session, !request.commandLine.isEmpty else {
                return
            }
            session.writeTaskNoBroadcast(request.commandLine + "\n")
        })
    }

    private static func existingGroupID(named name: String, in window: PseudoTerminal) -> String? {
        guard !name.isEmpty else {
            return nil
        }
        return window.tabs()?.first { $0.tabGroupID != nil && $0.tabGroupName == name }?.tabGroupID
    }

    private static func indexAfterGroup(_ groupID: String, in window: PseudoTerminal) -> NSNumber? {
        guard let last = window.tabs(inGroup: groupID)?.last else {
            return nil
        }
        let index = window.index(of: last)
        return index == NSNotFound ? nil : NSNumber(value: index + 1)
    }

    /// Puts the tab in its group. The color marks the group once rather than every
    /// tab in it, and an existing group keeps the color it has.
    private static func place(_ session: PTYSession, groupID: String?, request: Request, in window: PseudoTerminal) {
        if let groupID {
            window.addTab(for: session, toGroupWithID: groupID)
        } else if !request.groupName.isEmpty, let tab = window.tab(for: session) {
            let newGroupID = window.addTab(tab, toNewGroupWithName: request.groupName)
            if let color = request.color, let newGroupID {
                window.setTabGroupColor(color, forGroupID: newGroupID)
            }
        } else if let color = request.color {
            // Belongs to the session, not the profile, so that it is saved and restored.
            session.tabColor = color
        }
    }
}
