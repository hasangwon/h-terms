import AppKit

let suite = "h-terms.tests.\(ProcessInfo.processInfo.processIdentifier)"
let testDefaults = UserDefaults(suiteName: suite)!
var failures = 0

func check(_ name: String, _ passed: Bool) {
    if !passed {
        failures += 1
        print("실패: \(name)")
    }
}

func item(_ name: String, group: String = "", color: String = "#111111", symbol: String = "terminal") -> LaunchItem {
    return LaunchItem(name: name, symbolName: symbol, groupName: group, tabColorHex: color)
}

// MARK: - 실행 항목

var claude = item("Claude")
claude.command = " claude "
claude.environment = [.init(name: "DIR", value: "~/x"), .init(name: "", value: "1"), .init(name: "A=B", value: "1")]
check("명령 뒤에 추가 동작을 붙임", claude.commandLine(variant: .init(name: "이어 하기", arguments: "--resume")) == "claude --resume")
check("추가 동작이 없으면 명령만", claude.commandLine(variant: nil) == "claude")
check("환경 변수: 잘못된 이름은 빼고 ~ 는 홈 폴더로", claude.environmentDictionary == ["DIR": NSHomeDirectory() + "/x"])
check("이름이 비면 대신할 이름", !item("  ").displayName.isEmpty)

// MARK: - 저장

testDefaults.set([["name": "옛 항목", "command": "ls", "folderMode": "없는 값"], "깨진 값", ["name": "둘째"]], forKey: "LaunchItems")
let store = LaunchItemStore(userDefaults: testDefaults)
check("깨진 항목만 빼고 불러옴", store.items.map(\.name) == ["옛 항목", "둘째"])
check("모르는 값은 기본값으로", store.items.first?.folderMode == .ask)
check("색이 없던 항목은 서로 다른 색을 받음", Set(store.items.map(\.tabColorHex)).count == 2)
store.items.append(claude)
check("저장한 뒤 다시 불러와도 같음", LaunchItemStore(userDefaults: testDefaults).items == store.items)
for number in 1...10 {
    store.noteRecentFolder("/폴더\(number)")
}
store.noteRecentFolder("/폴더5")
check("최근 폴더: 8개까지, 방금 쓴 것이 맨 앞, 중복 없음",
      store.recentFolders.count == 8 && store.recentFolders.first == "/폴더5" && Set(store.recentFolders).count == 8)

// MARK: - 탭 묶음

let web = item("웹", group: "회사", color: "#222222")
let admin = item("관리자", group: "회사", color: "#333333", symbol: "globe")
let alone = item("혼자")
let twin = item("혼자")
let items = [web, admin, alone, twin]
check("같은 그룹 이름끼리 한 묶음", LaunchGroup.members(of: admin, in: items).map(\.id) == [web.id, admin.id])
check("묶음 색은 첫 항목의 색", LaunchGroup(of: admin, in: items).colorHex == "#222222")
check("아이콘이 다르면 공용 아이콘", LaunchGroup(of: web, in: items).symbolName == "square.on.square")
check("이름만 같은 항목은 따로 묶음", LaunchGroup.members(of: alone, in: items).map(\.id) == [alone.id])

let groupID = LaunchGroup.newGroupID(for: alone)
let window = PseudoTerminal([PTYTab(group: nil), PTYTab(group: groupID, name: "혼자")])
check("열린 묶음을 찾음", LaunchGroup.existingGroupID(for: alone, in: items, window: window) == groupID)
check("남의 묶음에는 안 들어감", LaunchGroup.existingGroupID(for: twin, in: items, window: window) == nil)
check("실행 항목과 무관한 묶음", LaunchGroup(groupID: "다른 것", name: "메모", in: items) == nil)

let live = PTYTab(group: LaunchGroup.newGroupID(for: claude), name: "Claude")
let other = PTYTab(group: "다른 것", name: "메모")
iTermController.shared.windows = [PseudoTerminal([live, other])]
let updater = LaunchGroupUpdater(store: store)
store.items[2].name = "클로드"
store.setColorHex("#ABCDEF", ofGroupOf: store.items[2])
check("이름과 색을 바꾸면 열린 묶음도 바뀜",
      live.tabGroupName == "클로드" && live.tabGroupColor?.srgbHexString() == "#ABCDEF")
check("다른 묶음은 그대로", other.tabGroupName == "메모" && other.tabGroupColor == nil)

// MARK: - 탭 표시

func activity(_ text: String?) -> TabActivity {
    let status = iTermSessionTabStatus()
    status.statusText = text
    return status.activity
}
check("작업 상태 읽기",
      activity("Working") == .running && activity("Done") == .finished && activity("Waiting") == .needsUser &&
      activity("Error") == .failed && activity("Idle") == .quiet && activity("50%") == .other && activity(nil) == .other)

// MARK: - 문제 신고

func crash(symbol: String, bundleID: String = "my.app") -> CrashReport? {
    let header = #"{"app_version":"1.0.0","bundleID":"\#(bundleID)"}"#
    let frame = #"{"imageIndex":0,"symbol":"\#(symbol)"}"#
    let frames = Array(repeating: frame, count: 40).joined(separator: ",")
    let body = #"{"exception":{"type":"EXC_CRASH","signal":"SIGABRT"},"usedImages":[{"name":"iTerm2","path":"/Users/someone/x"}],"threads":[{"frames":[]},{"triggered":true,"frames":[\#(frames)]}]}"#
    return CrashReport(text: header + "\n" + body, date: Date(), bundleID: "my.app")
}
let summary = crash(symbol: "main")?.summary ?? ""
check("충돌 요약: 버전, 이유, 함수 15개", summary.hasPrefix("1.0.0\nEXC_CRASH · SIGABRT\niTerm2  main\n") && summary.split(separator: "\n").count == 17)
check("충돌 요약에 경로가 없음", !summary.contains("/Users/"))
check("다른 앱의 충돌은 무시", crash(symbol: "main", bundleID: "com.googlecode.iterm2") == nil)
check("깨진 기록은 무시", CrashReport(text: "{}\n깨짐", date: Date(), bundleID: "my.app") == nil)
let longest = ForkLinks.newIssue(["template": "bug_report.yml", "crash": crash(symbol: String(repeating: "$s6iTerm", count: 200))?.summary ?? ""])
check("아주 긴 함수 이름이어도 이슈 주소는 8000자 안", longest.absoluteString.count < 8000 && longest.absoluteString.count > 1000)
check("이슈 주소의 더하기 기호", ForkLinks.newIssue(["crash": "a+b"]).absoluteString.hasSuffix("crash=a%2Bb"))

testDefaults.removePersistentDomain(forName: suite)
print(failures == 0 ? "모두 통과" : "\(failures)개 실패")
exit(failures == 0 ? 0 : 1)
