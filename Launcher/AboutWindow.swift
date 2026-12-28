//
//  AboutWindow.swift
//  iTerm2SharedARC
//

import AppKit
import SwiftUI

final class AboutWindowController: InfoWindowController {
    static let shared = AboutWindowController()

    private init() {
        super.init(title: LauncherStrings.about(ForkIdentity.name), content: AboutView())
    }

    required init?(coder: NSCoder) {
        it_fatalError("init(coder:) has not been implemented")
    }
}

private struct AboutView: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: 22) {
            AppTitle(title: ForkIdentity.name)
            Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 5) {
                row(LauncherStrings.version, "\(ForkIdentity.version) (\(ForkIdentity.build))")
                if let commit = ForkIdentity.commit {
                    row(LauncherStrings.commit, commit, url: ForkLinks.commit(commit))
                }
                row(LauncherStrings.basedOn, "iTerm2 \(ForkIdentity.upstreamVersion)", url: ForkLinks.upstream)
            }
            HStack(spacing: 8) {
                Button("GitHub") { openURL(ForkLinks.repository) }
                Button(LauncherStrings.guide) { openURL(ForkLinks.guide) }
                Button(LauncherStrings.whatsNew) { openURL(ForkLinks.changelog) }
                Button(LauncherStrings.license) { openURL(ForkLinks.license) }
            }
            VStack(spacing: 3) {
                if let copyright = ForkIdentity.copyright {
                    Text(copyright)
                }
                HStack(spacing: 4) {
                    Text("iTerm2 © George Nachman")
                    Text("·")
                    Link(LauncherStrings.supportUpstream, destination: ForkLinks.upstreamDonation)
                }
            }
            .font(.caption)
            .foregroundColor(.secondary)
        }
        .padding(.horizontal, 36)
        .padding(.top, 36)
        .padding(.bottom, 24)
        .fixedSize()
    }

    private func row(_ label: String, _ value: String, url: URL? = nil) -> some View {
        GridRow {
            Text(label)
                .foregroundColor(.secondary)
                .gridColumnAlignment(.trailing)
            if let url {
                Link(value, destination: url)
            } else {
                Text(value).textSelection(.enabled)
            }
        }
    }
}
