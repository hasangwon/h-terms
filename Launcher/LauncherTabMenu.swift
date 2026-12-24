//
//  LauncherTabMenu.swift
//  iTerm2SharedARC
//
//  Makes a tab's title easy to change from its context menu. iTerm2's own item
//  is among the others and opens a sheet for interpolated strings. This one
//  comes first and takes plain text, starting from the title the tab has now.
//

import AppKit

@objc(iTermLauncherTabMenu)
final class LauncherTabMenu: NSObject {
    @objc(customizeMenu:forTab:inWindow:)
    static func customize(_ menu: NSMenu, for tab: PTYTab, in window: PseudoTerminal) {
        let stockAction = NSSelectorFromString("renameTabContextualMenuAction:")
        if let stockItem = menu.items.first(where: { $0.action == stockAction }) {
            menu.removeItem(stockItem)
        }
        let item = ActionMenuItem(LauncherStrings.editTitle, symbolName: nil) { [weak tab, weak window] in
            if let tab, let window {
                editTitle(of: tab, in: window)
            }
        }
        menu.insertItem(item, at: 0)
        menu.insertItem(.separator(), at: 1)
    }

    private static func editTitle(of tab: PTYTab, in window: PseudoTerminal) {
        guard let parent = window.window else {
            return
        }
        let original = tab.title ?? ""
        let field = NSTextField(string: original)
        field.frame = NSRect(x: 0, y: 0, width: 300, height: 24)
        field.usesSingleLineMode = true
        field.cell?.isScrollable = true

        let warning = iTermWarning()
        warning.heading = LauncherStrings.editTitleHeading
        warning.title = LauncherStrings.editTitleHint
        warning.actionLabels = [iTermLocalizedOK(), iTermLocalizedCancel()]
        warning.cancelLabel = iTermLocalizedCancel()
        warning.warningType = .kiTermWarningTypePersistent
        warning.accessory = field
        warning.remoteInputs = [.textInput(withIdentifier: "title",  // Localization unneeded
                                           label: nil,
                                           textField: field)]
        warning.initialFirstResponder = field
        warning.window = parent
        warning.runModalAsync { [weak tab, weak window] selection, _ in
            guard selection == .kiTermWarningSelection0,
                  let tab,
                  window?.tabs()?.contains(tab) == true else {
                return
            }
            field.validateEditing()
            let title = field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
            guard title != original else {
                // Setting it would freeze a title that the program in the tab still updates.
                return
            }
            // An override is an interpolated string. Escape it so it shows as typed.
            tab.titleOverride = title.replacingOccurrences(of: "\\", with: "\\\\")
        }
    }
}
