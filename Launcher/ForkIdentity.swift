//
//  ForkIdentity.swift
//  iTerm2SharedARC
//
//  What this build is called and where it lives. The values come from
//  Info.plist, where tools/package.sh writes what tools/config.sh says.
//

import Foundation

@objc(iTermForkIdentity)
final class ForkIdentity: NSObject {
    static let name = string("CFBundleName") ?? "iTerm2"
    static let version = string("CFBundleShortVersionString") ?? "unknown"
    static let build = string("CFBundleVersion") ?? "unknown"
    static let commit = string("ITForkCommit")
    static let developer = string("ITForkDeveloper")
    static let copyright = string("NSHumanReadableCopyright")

    /// The iTerm2 version this is built on. Programs in the terminal ask for it
    /// to find out which iTerm2 features they can use, so they must not be told
    /// this build’s own version.
    @objc static let upstreamVersion = string("ITForkUpstreamVersion") ?? version

    private static func string(_ key: String) -> String? {
        return Bundle.main.object(forInfoDictionaryKey: key) as? String
    }
}

enum ForkLinks {
    static let repository = URL(string: Bundle.main.object(forInfoDictionaryKey: "ITForkRepositoryURL") as? String
                                ?? "https://github.com/gnachman/iTerm2")!
    static let guide = repository.appendingPathComponent("blob/main/docs/guide.md")
    static let changelog = repository.appendingPathComponent("blob/main/CHANGELOG.md")
    static let license = repository.appendingPathComponent("blob/main/LICENSE")
    static let upstream = URL(string: "https://iterm2.com")!
    static let upstreamManual = URL(string: "https://iterm2.com/documentation.html")!
    static let upstreamDonation = URL(string: "https://iterm2.com/donate.html")!

    static func commit(_ hash: String) -> URL {
        return repository.appendingPathComponent("commit").appendingPathComponent(hash)
    }

    /// The page for writing an issue. Each field name is the id of an input in
    /// the template, or title and body when there is no template.
    static func newIssue(_ fields: [String: String]) -> URL {
        var components = URLComponents(url: repository.appendingPathComponent("issues/new"),
                                       resolvingAgainstBaseURL: false)!
        components.queryItems = fields.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
        // A plus sign is legal in a query, but GitHub reads it as a space.
        components.percentEncodedQuery = components.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B")
        return components.url!
    }
}
