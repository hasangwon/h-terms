//
//  LaunchGroup.swift
//  iTerm2SharedARC
//
//  The tab group a launch item's tabs go in. An item has a group of its own,
//  named after it, unless it names one: items that name the same group share it
//  and its color. Naming another item joins that item's group.
//

import AppKit
import Combine

struct LaunchGroup: Equatable {
    let name: String
    let colorHex: String
    let symbolName: String

    /// For a group whose items have different icons.
    private static let mixedSymbolName = SFSymbol.squareOnSquare.rawValue

    init(of item: LaunchItem, in items: [LaunchItem]) {
        let members = Self.members(of: item, in: items)
        name = item.effectiveGroupName
        colorHex = members.first?.tabColorHex ?? item.tabColorHex
        symbolName = members.allSatisfy { $0.symbolName == item.symbolName } ? item.symbolName : Self.mixedSymbolName
    }

    var color: NSColor? {
        return NSColor(fromHexString: colorHex)
    }

    /// The items whose tabs go in the same group as this one's, including it.
    static func members(of item: LaunchItem, in items: [LaunchItem]) -> [LaunchItem] {
        guard isShared(item, in: items) else {
            return [item]
        }
        return items.filter { $0.effectiveGroupName == item.effectiveGroupName }
    }

    /// Two items that merely have the same name don't share a group. One has to ask to.
    private static func isShared(_ item: LaunchItem, in items: [LaunchItem]) -> Bool {
        return !item.trimmedGroupName.isEmpty || items.contains { $0.trimmedGroupName == item.effectiveGroupName }
    }
}

// MARK: - Groups in windows

// A group's id starts with the id of the item that made it, so the group is still
// known to be that item's after either is renamed, or after a relaunch. The rest is
// unique because each window has its own group and iTerm2 expects different ids.
extension LaunchGroup {
    private static func idPrefix(_ item: LaunchItem) -> String {
        return "LaunchItem.\(item.id.uuidString)."
    }

    static func newGroupID(for item: LaunchItem) -> String {
        return idPrefix(item) + UUID().uuidString
    }

    /// The group in the window that the item's tabs should join, if there is one.
    static func existingGroupID(for item: LaunchItem, in items: [LaunchItem], window: PseudoTerminal) -> String? {
        let tabs = (window.tabs() ?? []).filter { $0.tabGroupID != nil }
        if let own = tabs.first(where: { $0.tabGroupID.hasPrefix(idPrefix(item)) }) {
            return own.tabGroupID
        }
        guard isShared(item, in: items) else {
            return nil
        }
        return tabs.first { $0.tabGroupName == item.effectiveGroupName }?.tabGroupID
    }

    /// Nil if the group in the window has nothing to do with launch items.
    init?(groupID: String, name: String, in items: [LaunchItem]) {
        let owner = items.first { groupID.hasPrefix(Self.idPrefix($0)) }
            ?? items.first { $0.trimmedGroupName == name && !name.isEmpty }
        guard let owner else {
            return nil
        }
        self.init(of: owner, in: items)
    }

    private static let icons = {
        let cache = NSCache<NSString, NSImage>()
        cache.countLimit = 64
        return cache
    }()

    /// What the tab bar shows before the name of a group.
    static func icon(groupID: String, name: String, color: NSColor) -> NSImage? {
        guard let symbolName = LaunchGroup(groupID: groupID,
                                           name: name,
                                           in: LaunchItemStore.shared.items)?.symbolName else {
            return nil
        }
        // Colors that suit a fill are too dim for thin lines on a dark bar.
        let isDark = NSAppearance.currentDrawing().bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
        let color = (isDark ? color.blended(withFraction: 0.4, of: .white) : nil) ?? color
        let key = "\(symbolName) \(color.srgbHexString())" as NSString
        if let icon = icons.object(forKey: key) {
            return icon
        }
        let configuration = NSImage.SymbolConfiguration(pointSize: 11, weight: .semibold)
            .applying(NSImage.SymbolConfiguration(paletteColors: [color]))
        guard let icon = NSImage(systemSymbolName: symbolName,
                                 accessibilityDescription: nil)?.withSymbolConfiguration(configuration) else {
            return nil
        }
        icons.setObject(icon, forKey: key)
        return icon
    }
}

/// Makes groups that are already open follow changes to launch items. Only what
/// changed is applied, so a group keeps a name or color the user gave just it.
final class LaunchGroupUpdater {
    private var subscription: AnyCancellable?

    init(store: LaunchItemStore) {
        subscription = store.$items
            .scan((old: [LaunchItem](), new: [LaunchItem]())) { (old: $0.new, new: $1) }
            .dropFirst()  // The items there were to begin with
            .sink { Self.update(from: $0.old, to: $0.new) }
    }

    private static func update(from old: [LaunchItem], to new: [LaunchItem]) {
        for window in iTermController.sharedInstance()?.terminals() ?? [] {
            var changed = false
            for tab in window.tabs() ?? [] {
                guard let groupID = tab.tabGroupID,
                      let was = LaunchGroup(groupID: groupID, name: tab.tabGroupName ?? "", in: old),
                      let now = LaunchGroup(groupID: groupID, name: tab.tabGroupName ?? "", in: new),
                      was != now else {
                    continue
                }
                changed = true
                if was.name != now.name {
                    tab.setName(now.name, ofTabGroup: groupID)
                }
                if was.colorHex != now.colorHex {
                    tab.setColor(now.color, ofTabGroup: groupID)
                }
            }
            if changed {
                window.updateTabColors()
                window.contentView?.tabBarControl?.needsDisplay = true
            }
        }
    }
}
