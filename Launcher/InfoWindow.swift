//
//  InfoWindow.swift
//  iTerm2SharedARC
//
//  The look that the About, welcome and crash windows share.
//

import AppKit
import SwiftUI

class InfoWindowController: NSWindowController {
    init<Content: View>(title: String, content: Content) {
        let window = NSWindow(contentViewController: NSHostingController(rootView: content))
        window.title = title
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.styleMask = [.titled, .closable, .fullSizeContentView]
        window.isMovableByWindowBackground = true
        window.isReleasedWhenClosed = false
        window.isRestorable = false
        super.init(window: window)
    }

    required init?(coder: NSCoder) {
        it_fatalError("init(coder:) has not been implemented")
    }

    func show() {
        if window?.isVisible != true {
            window?.center()
        }
        window?.makeKeyAndOrderFront(nil)
    }
}

/// The app’s icon over its name, with the developer’s name smaller beside it.
struct AppTitle: View {
    let title: String

    var body: some View {
        VStack(spacing: 10) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 96, height: 96)
                .accessibilityHidden(true)
            VStack(spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text(title)
                        .font(.system(size: 26, weight: .semibold))
                    if let developer = ForkIdentity.developer {
                        Text(LauncherStrings.byDeveloper(developer))
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                    }
                }
                Text(LauncherStrings.tagline)
                    .foregroundColor(.secondary)
            }
        }
    }
}
