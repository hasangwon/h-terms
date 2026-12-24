//
//  LauncherStrings.swift
//  iTerm2SharedARC
//
//  Every string the launcher shows. They live in their own table,
//  Launcher.xcstrings, so merging iTerm2’s catalog never touches them.
//

import Foundation

enum LauncherStrings {
    static let newTerminal = String(localized: "Launcher.NewTerminal",
        defaultValue: "New Terminal",
        table: "Launcher",
        comment: "Button and menu item that open a terminal in a new tab")
    static let newTerminalToolTip = String(localized: "Launcher.NewTerminalToolTip",
        defaultValue: "Open a terminal in a new tab",
        table: "Launcher",
        comment: "Tooltip for the button under a vertical tab bar that opens a terminal")
    static let menuToolTip = String(localized: "Launcher.MenuToolTip",
        defaultValue: "Open in a folder or start a launch item",
        table: "Launcher",
        comment: "Tooltip for the button that opens the launcher menu")
    static let launcher = String(localized: "Launcher.Launcher",
        defaultValue: "Launch",
        table: "Launcher",
        comment: "Title of the submenu in the Shell menu that lists launch items")
    static let openInFolder = String(localized: "Launcher.OpenInFolder",
        defaultValue: "Open in Folder",
        table: "Launcher",
        comment: "Menu item whose submenu opens a terminal in a folder")
    static let chooseFolder = String(localized: "Launcher.ChooseFolder",
        defaultValue: "Choose Folder…",
        table: "Launcher",
        comment: "Menu item and button that open a panel for choosing a folder")
    static let openButton = String(localized: "Launcher.OpenButton",
        defaultValue: "Open",
        table: "Launcher",
        comment: "Default button in the panel for choosing a folder")
    static let openTerminalPrompt = String(localized: "Launcher.OpenTerminalPrompt",
        defaultValue: "Choose a folder to open a terminal in.",
        table: "Launcher",
        comment: "Message in the panel for choosing a folder")
    static func launchPrompt(_ name: String) -> String {
        return String(localized: "Launcher.LaunchPrompt",
                      defaultValue: "Choose a folder for \(name).",
                      table: "Launcher",
                      comment: "Message in the panel for choosing a folder. The placeholder is the name of a launch item.")
    }
    static let start = String(localized: "Launcher.Start",
        defaultValue: "Start",
        table: "Launcher",
        comment: "Menu item that starts a launch item the usual way, listed above its variations")
    static let addItem = String(localized: "Launcher.AddItem",
        defaultValue: "Add Launch Item…",
        table: "Launcher",
        comment: "Menu item and button that add a launch item")
    static let editItems = String(localized: "Launcher.EditItems",
        defaultValue: "Edit Launch Items…",
        table: "Launcher",
        comment: "Menu item that opens the window for changing launch items")
    static let removeItem = String(localized: "Launcher.RemoveItem",
        defaultValue: "Remove Launch Item",
        table: "Launcher",
        comment: "Button that removes the selected launch item")
    static let duplicateItem = String(localized: "Launcher.DuplicateItem",
        defaultValue: "Duplicate Launch Item",
        table: "Launcher",
        comment: "Button that duplicates the selected launch item")
    static let untitledItem = String(localized: "Launcher.UntitledItem",
        defaultValue: "Untitled",
        table: "Launcher",
        comment: "Name of a launch item that has not been named")
    static let editorTitle = String(localized: "Launcher.EditorTitle",
        defaultValue: "Launch Items",
        table: "Launcher",
        comment: "Title of the window for changing launch items")
    static let emptyHint = String(localized: "Launcher.EmptyHint",
        defaultValue: "A launch item runs a command in a folder you choose. Press + to add one.",
        table: "Launcher",
        comment: "Shown in the launch item window when there is nothing to edit")
    static let name = String(localized: "Launcher.Name",
        defaultValue: "Name",
        table: "Launcher",
        comment: "Label of a name field")
    static let icon = String(localized: "Launcher.Icon",
        defaultValue: "Icon",
        table: "Launcher",
        comment: "Label of the icon picker")
    static let useTabColor = String(localized: "Launcher.UseTabColor",
        defaultValue: "Use a color",
        table: "Launcher",
        comment: "Toggle that gives a launch item’s tab group, or its tabs if they have no group, a color")
    static let tabColor = String(localized: "Launcher.TabColor",
        defaultValue: "Color",
        table: "Launcher",
        comment: "Label of the color picker")
    static let group = String(localized: "Launcher.Group",
        defaultValue: "Tab group",
        table: "Launcher",
        comment: "Label of the field naming the tab group a launch item’s tabs join")
    static let noGroup = String(localized: "Launcher.NoGroup",
        defaultValue: "None",
        table: "Launcher",
        comment: "Placeholder in the tab group field when no group is named")
    static let command = String(localized: "Launcher.Command",
        defaultValue: "Command",
        table: "Launcher",
        comment: "Label of the command field")
    static let commandPrompt = String(localized: "Launcher.CommandPrompt",
        defaultValue: "Leave empty for a plain terminal",
        table: "Launcher",
        comment: "Placeholder in the command field")
    static let commandFooter = String(localized: "Launcher.CommandFooter",
        defaultValue: "The command is typed into your shell. The terminal stays open when it ends.",
        table: "Launcher",
        comment: "Explains what happens to the command")
    static let chooseFile = String(localized: "Launcher.ChooseFile",
        defaultValue: "Choose File…",
        table: "Launcher",
        comment: "Button that picks a program or script to run")
    static let folder = String(localized: "Launcher.Folder",
        defaultValue: "Folder",
        table: "Launcher",
        comment: "Label of the picker that says where the command runs")
    static let folderAsk = String(localized: "Launcher.FolderAsk",
        defaultValue: "Ask each time",
        table: "Launcher",
        comment: "Folder choice: show a panel each time")
    static let folderFixed = String(localized: "Launcher.FolderFixed",
        defaultValue: "Always the same",
        table: "Launcher",
        comment: "Folder choice: one folder")
    static let folderHome = String(localized: "Launcher.FolderHome",
        defaultValue: "Home folder",
        table: "Launcher",
        comment: "Folder choice: the home folder")
    static let path = String(localized: "Launcher.Path",
        defaultValue: "Path",
        table: "Launcher",
        comment: "Label of the folder path field")
    static let variants = String(localized: "Launcher.Variants",
        defaultValue: "Variations",
        table: "Launcher",
        comment: "Section listing other ways to start the same command")
    static let addVariant = String(localized: "Launcher.AddVariant",
        defaultValue: "Add Variation",
        table: "Launcher",
        comment: "Button that adds another way to start the command")
    static let variantArguments = String(localized: "Launcher.VariantArguments",
        defaultValue: "Added to the end of the command",
        table: "Launcher",
        comment: "Label of the field with what a variation adds to the command")
    static let environment = String(localized: "Launcher.Environment",
        defaultValue: "Environment Variables",
        table: "Launcher",
        comment: "Section listing environment variables")
    static let addVariable = String(localized: "Launcher.AddVariable",
        defaultValue: "Add Variable",
        table: "Launcher",
        comment: "Button that adds an environment variable")
    static let value = String(localized: "Launcher.Value",
        defaultValue: "Value",
        table: "Launcher",
        comment: "Label of an environment variable’s value field")
    static let remove = String(localized: "Launcher.Remove",
        defaultValue: "Remove",
        table: "Launcher",
        comment: "Button that removes a row")
    static let editTitle = String(localized: "Launcher.EditTitle",
        defaultValue: "Edit Title…",
        table: "Launcher",
        comment: "Tab context menu item that changes the tab’s title")
    static let editTitleHeading = String(localized: "Launcher.EditTitleHeading",
        defaultValue: "Edit Title",
        table: "Launcher",
        comment: "Heading of the sheet that changes a tab’s title")
    static let editTitleHint = String(localized: "Launcher.EditTitleHint",
        defaultValue: "Leave it empty to go back to the automatic title.",
        table: "Launcher",
        comment: "Explanation in the sheet that changes a tab’s title")
    static func upstreamUpdateAvailable(_ version: String) -> String {
        return String(localized: "Launcher.UpstreamUpdateAvailable",
                      defaultValue: "iTerm2 \(version) is available. This build has its own additions, so the new version has to be merged and built.",
                      table: "Launcher",
                      comment: "Shown when the official iTerm2 has a newer version. The placeholder is its version number.")
    }
}
