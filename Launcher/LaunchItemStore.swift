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
        items = objects.compactMap { object in
            guard let data = try? PropertyListSerialization.data(fromPropertyList: object, format: .binary, options: 0) else {
                return nil
            }
            return try? PropertyListDecoder().decode(LaunchItem.self, from: data)
        }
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
