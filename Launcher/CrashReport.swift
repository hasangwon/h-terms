//
//  CrashReport.swift
//  iTerm2SharedARC
//

import Foundation

/// A crash report that macOS saved: one line of JSON about the app, then JSON about the crash.
struct CrashReport {
    let date: Date
    /// What went wrong and in which functions. It leaves out paths, which have
    /// the person’s name in them.
    let summary: String

    private static let frameCount = 15
    // The summary goes in a web address, and GitHub refuses one over about 8,000
    // characters. A Swift function’s name alone can be over 1,000.
    private static let maximumFrameLength = 200

    static func newest(executable: String, bundleID: String, after lastDate: Date) -> CrashReport? {
        let folder = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Logs/DiagnosticReports")
        let files = (try? FileManager.default.contentsOfDirectory(at: folder,
                                                                  includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        // iTerm2 has the same executable name, so the name alone doesn’t say whose crash it is.
        return files
            .filter { $0.pathExtension == "ips" && $0.lastPathComponent.hasPrefix(executable + "-") }
            .compactMap { url -> (URL, Date)? in
                guard let date = try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate,
                      date > lastDate else {
                    return nil
                }
                return (url, date)
            }
            .sorted { $0.1 > $1.1 }
            .lazy
            .compactMap { CrashReport(url: $0.0, date: $0.1, bundleID: bundleID) }
            .first
    }

    private init?(url: URL, date: Date, bundleID: String) {
        guard let text = try? String(contentsOf: url, encoding: .utf8) else {
            return nil
        }
        self.init(text: text, date: date, bundleID: bundleID)
    }

    init?(text: String, date: Date, bundleID: String) {
        let parts = text.split(separator: "\n", maxSplits: 1)
        guard parts.count == 2,
              let header = Self.object(parts[0]), header["bundleID"] as? String == bundleID,
              let body = Self.object(parts[1]) else {
            return nil
        }
        self.date = date
        summary = ([header["app_version"] as? String, Self.reason(body)].compactMap { $0 } + Self.frames(body))
            .joined(separator: "\n")
    }

    private static func object(_ json: Substring) -> [String: Any]? {
        return try? JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any]
    }

    private static func reason(_ body: [String: Any]) -> String? {
        let exception = body["exception"] as? [String: Any]
        let termination = body["termination"] as? [String: Any]
        let parts = [exception?["type"], exception?["signal"], termination?["indicator"]].compactMap { $0 as? String }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private static func frames(_ body: [String: Any]) -> [String] {
        let threads = body["threads"] as? [[String: Any]] ?? []
        let images = body["usedImages"] as? [[String: Any]] ?? []
        let crashed = threads.first { $0["triggered"] as? Bool == true }
        return (crashed?["frames"] as? [[String: Any]] ?? []).prefix(frameCount).map { frame in
            let index = frame["imageIndex"] as? Int ?? -1
            let image = images.indices.contains(index) ? images[index]["name"] as? String : nil
            let symbol = frame["symbol"] as? String ?? "+\(frame["imageOffset"] as? Int ?? 0)"
            return String("\(image ?? "?")  \(symbol)".prefix(maximumFrameLength))
        }
    }
}
