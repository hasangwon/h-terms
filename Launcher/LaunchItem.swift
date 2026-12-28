//
//  LaunchItem.swift
//  iTerm2SharedARC
//
//  Something the user can start from the launcher: a command, where to run it,
//  and how its tab is shown. It knows nothing about any particular program.
//

import Foundation

struct LaunchItem: Codable, Equatable, Identifiable {
    /// Where the command runs.
    enum FolderMode: String, Codable, CaseIterable {
        case ask
        case fixed
        case home
    }

    struct Variable: Codable, Equatable, Identifiable {
        var id = UUID()
        var name = ""
        var value = ""
    }

    /// The same command with something added to the end, such as a flag that resumes.
    struct Variant: Codable, Equatable, Identifiable {
        var id = UUID()
        var name = ""
        var arguments = ""
    }

    static let defaultSymbolName = SFSymbol.terminal.rawValue

    var id = UUID()
    var name = ""
    var symbolName = LaunchItem.defaultSymbolName
    var command = ""
    var folderMode = FolderMode.ask
    var folderPath = ""
    var environment = [Variable]()
    var variants = [Variant]()
    /// The tab group to share with other items. Empty means one of its own. See LaunchGroup.
    var groupName = ""
    /// The color of the group.
    var tabColorHex = ""
}

extension LaunchItem {
    private enum CodingKeys: String, CodingKey {
        case id, name, symbolName, command, folderMode, folderPath
        case environment, variants, groupName, tabColorHex
    }

    /// Every key is optional so an item saved by an older or newer version still loads.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        func value<T: Decodable>(_ key: CodingKeys, _ fallback: T) -> T {
            return ((try? container.decodeIfPresent(T.self, forKey: key)) ?? nil) ?? fallback
        }
        self.init(id: value(.id, UUID()),
                  name: value(.name, ""),
                  symbolName: value(.symbolName, Self.defaultSymbolName),
                  command: value(.command, ""),
                  folderMode: value(.folderMode, .ask),
                  folderPath: value(.folderPath, ""),
                  environment: value(.environment, []),
                  variants: value(.variants, []),
                  groupName: value(.groupName, ""),
                  tabColorHex: value(.tabColorHex, ""))
    }

    var trimmedGroupName: String {
        return groupName.trimmingCharacters(in: .whitespaces)
    }

    var effectiveGroupName: String {
        return trimmedGroupName.isEmpty ? displayName : trimmedGroupName
    }

    var displayName: String {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        return trimmed.isEmpty ? LauncherStrings.untitledItem : trimmed
    }

    func commandLine(variant: Variant?) -> String {
        return [command, variant?.arguments ?? ""]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    var environmentDictionary: [String: String] {
        let pairs = environment.compactMap { variable -> (String, String)? in
            let name = variable.name.trimmingCharacters(in: .whitespaces)
            guard !name.isEmpty, !name.contains("=") else {
                return nil
            }
            return (name, (variable.value as NSString).expandingTildeInPath)
        }
        return Dictionary(pairs, uniquingKeysWith: { _, last in last })
    }
}
