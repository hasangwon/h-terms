//
//  LaunchItemStore.swift
//  iTerm2SharedARC
//
//  The user's launch items and the folders they opened recently.
//

import Combine
import Foundation

final class LaunchItemStore: ObservableObject {
    static let shared = LaunchItemStore(userDefaults: iTermUserDefaults.userDefaults())

    private static let itemsKey = "LaunchItems"
    // NoSync: a list of recent folders is not a setting.
    private static let recentFoldersKey = "NoSyncLauncherRecentFolders"
    static let maximumRecentFolders = 8

    @Published var items: [LaunchItem] {
        didSet {
            if items != oldValue {
                saveItems()
            }
        }
    }

    private let userDefaults: UserDefaults

    init(userDefaults: UserDefaults) {
        self.userDefaults = userDefaults
        // Decode one at a time so a damaged item doesn't take the others with it.
        let objects = userDefaults.array(forKey: Self.itemsKey) ?? []
        var items: [LaunchItem] = objects.compactMap { object in
            guard let data = try? PropertyListSerialization.data(fromPropertyList: object, format: .binary, options: 0) else {
                return nil
            }
            return try? PropertyListDecoder().decode(LaunchItem.self, from: data)
        }
        // Color is what tells one item's tabs from another's, so none goes without.
        for index in items.indices where items[index].tabColorHex.isEmpty {
            items[index].tabColorHex = Self.unusedColorHex(in: items)
        }
        self.items = items
    }

    private func saveItems() {
        do {
            let data = try PropertyListEncoder().encode(items)
            let object = try PropertyListSerialization.propertyList(from: data, options: [], format: nil)
            userDefaults.set(object, forKey: Self.itemsKey)
        } catch {
            RLog("Failed to save launch items: \(error)")
        }
    }

    // MARK: - Colors

    // Muted, and far enough apart to tell groups from each other at a glance.
    private static let palette = ["#5E7FA3", "#8A6E55", "#5B7D6B", "#8B6A94",
                                  "#A3645F", "#4C8489", "#8F7E3F", "#6E6CA8"]

    /// The palette's first color that the fewest items have.
    static func unusedColorHex(in items: [LaunchItem]) -> String {
        let used = items.map { $0.tabColorHex.uppercased() }
        func count(_ hex: String) -> Int {
            return used.filter { $0 == hex }.count
        }
        return palette.min { count($0) < count($1) } ?? palette[0]
    }

    /// Changes the color of the item's group, which every item in the group has.
    func setColorHex(_ hex: String, ofGroupOf item: LaunchItem) {
        let members = Set(LaunchGroup.members(of: item, in: items).map(\.id))
        items = items.map { item in
            var item = item
            if members.contains(item.id) {
                item.tabColorHex = hex
            }
            return item
        }
    }

    // MARK: - Recent folders

    var recentFolders: [String] {
        return userDefaults.stringArray(forKey: Self.recentFoldersKey) ?? []
    }

    func noteRecentFolder(_ path: String) {
        let others = recentFolders.filter { $0 != path }
        userDefaults.set(Array(([path] + others).prefix(Self.maximumRecentFolders)), forKey: Self.recentFoldersKey)
    }

    func forgetRecentFolder(_ path: String) {
        userDefaults.set(recentFolders.filter { $0 != path }, forKey: Self.recentFoldersKey)
    }
}
