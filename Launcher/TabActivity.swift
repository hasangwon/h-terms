//
//  TabActivity.swift
//  iTerm2SharedARC
//
//  What a tab says about the program in it, taken from the status the program
//  reports (see iTermSessionTabStatus). iTerm2 draws every status as a dot, and
//  a finished turn and an idle program get the same green one, so a bar full of
//  idle tabs looks like a bar full of news. Here a running program spins, a
//  result or a question nobody has looked at yet has a mark of its own shape,
//  and an idle program has nothing.
//

import AppKit

@objc(iTermTabActivity)
enum TabActivity: Int {
    /// No status, or one with a text of its own: draw what iTerm2 draws.
    case other
    /// Nothing is going on and nothing is waiting to be seen.
    case quiet
    case running
    case finished
    case needsUser
    case failed
}

extension iTermSessionTabStatus {
    /// Matches the status text the way StatusPrioritySettings does by default:
    /// lowercased English substrings, most urgent first.
    @objc var activity: TabActivity {
        guard let text = statusText?.lowercased() else {
            return .other
        }
        let activities: [(String, TabActivity)] = [("wait", .needsUser),
                                                   ("done", .finished),
                                                   ("error", .failed),
                                                   ("work", .running),
                                                   ("background", .running),
                                                   ("idle", .quiet)]
        return activities.first { text.contains($0.0) }?.1 ?? .other
    }
}

@objc(iTermTabActivityMark)
final class TabActivityMark: NSObject {
    /// The icon for an activity, or nil for one that has no icon.
    @objc(imageForActivity:)
    static func image(for activity: TabActivity) -> NSImage? {
        switch activity {
        case .finished: return finished
        case .needsUser: return needsUser
        case .failed: return failed
        case .other, .quiet, .running: return nil
        }
    }

    private static let finished = image(.checkmarkCircleFill, .systemGreen)
    private static let needsUser = image(.exclamationmarkCircleFill, .systemOrange)
    private static let failed = image(.xmarkCircleFill, .systemRed)

    private static func image(_ symbol: SFSymbol, _ color: NSColor) -> NSImage? {
        let configuration = NSImage.SymbolConfiguration(pointSize: 13, weight: .bold)
            .applying(NSImage.SymbolConfiguration(paletteColors: [.white, color]))
        guard let mark = NSImage(systemSymbolName: symbol.rawValue,
                                 accessibilityDescription: nil)?.withSymbolConfiguration(configuration) else {
            return nil
        }
        // Tabs stretch their icon to a square, so center the symbol in one.
        return NSImage(size: NSSize(width: 16, height: 16), flipped: false) { rect in
            mark.draw(in: NSRect(x: rect.midX - mark.size.width / 2,
                                 y: rect.midY - mark.size.height / 2,
                                 width: mark.size.width,
                                 height: mark.size.height))
            return true
        }
    }
}
