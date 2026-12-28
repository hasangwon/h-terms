// 시험하는 코드가 쓰는 iTerm2 쪽 이름들. 필요한 만큼만 흉내 낸다.
import AppKit

func RLog(_ message: String) {}

enum SFSymbol: String {
    case terminal
    case squareOnSquare = "square.on.square"
    case checkmarkCircleFill = "checkmark.circle.fill"
    case exclamationmarkCircleFill = "exclamationmark.circle.fill"
    case xmarkCircleFill = "xmark.circle.fill"
}

enum iTermUserDefaults {
    static func userDefaults() -> UserDefaults {
        return testDefaults
    }
}

class iTermSessionTabStatus: NSObject {
    var statusText: String?
}

final class PTYTab {
    var tabGroupID: String!
    var tabGroupName: String?
    var tabGroupColor: NSColor?

    init(group: String?, name: String? = nil) {
        tabGroupID = group
        tabGroupName = name
    }

    func setName(_ name: String, ofTabGroup groupID: String) {
        tabGroupName = name
    }

    func setColor(_ color: NSColor?, ofTabGroup groupID: String) {
        tabGroupColor = color
    }
}

final class PseudoTerminal {
    final class ContentView {
        var tabBarControl: NSView?
    }

    var contentView: ContentView?
    private let allTabs: [PTYTab]

    init(_ tabs: [PTYTab]) {
        allTabs = tabs
    }

    func tabs() -> [PTYTab]? {
        return allTabs
    }

    func updateTabColors() {}
}

final class iTermController {
    static let shared = iTermController()
    var windows = [PseudoTerminal]()

    static func sharedInstance() -> iTermController? {
        return shared
    }

    func terminals() -> [PseudoTerminal] {
        return windows
    }
}

extension NSColor {
    convenience init?(fromHexString hex: String) {
        guard hex.count == 7, let value = Int(hex.dropFirst(), radix: 16) else {
            return nil
        }
        self.init(srgbRed: CGFloat(value >> 16) / 255,
                  green: CGFloat(value >> 8 & 255) / 255,
                  blue: CGFloat(value & 255) / 255,
                  alpha: 1)
    }

    func srgbHexString() -> String {
        func byte(_ value: CGFloat) -> Int {
            return Int((value * 255).rounded())
        }
        return String(format: "#%02X%02X%02X", byte(redComponent), byte(greenComponent), byte(blueComponent))
    }
}
