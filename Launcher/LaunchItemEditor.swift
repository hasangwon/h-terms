//
//  LaunchItemEditor.swift
//  iTerm2SharedARC
//
//  The window for adding and changing launch items. Changes are saved as they
//  are made.
//

import AppKit
import SwiftUI
import UniformTypeIdentifiers

final class LaunchItemEditorWindowController: NSWindowController {
    static let shared = LaunchItemEditorWindowController()

    private let model = LaunchItemEditorModel(store: .shared)
    private let groupUpdater = LaunchGroupUpdater(store: .shared)

    private init() {
        let window = NSWindow(contentViewController: NSHostingController(rootView: LaunchItemEditorView(model: model)))
        window.title = LauncherStrings.editorTitle
        window.styleMask = [.titled, .closable, .resizable]
        window.setContentSize(NSSize(width: 720, height: 540))
        window.isReleasedWhenClosed = false
        window.center()
        super.init(window: window)
    }

    required init?(coder: NSCoder) {
        it_fatalError("init(coder:) has not been implemented")
    }

    func show() {
        model.selectFirstIfNeeded()
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
    }

    func showAddingItem() {
        model.add()
        show()
    }
}

final class LaunchItemEditorModel: ObservableObject {
    @Published var selection: LaunchItem.ID?
    let store: LaunchItemStore

    init(store: LaunchItemStore) {
        self.store = store
    }

    func selectFirstIfNeeded() {
        if !store.items.contains(where: { $0.id == selection }) {
            selection = store.items.first?.id
        }
    }

    func add() {
        var item = LaunchItem()
        item.name = LauncherStrings.untitledItem
        item.tabColorHex = LaunchItemStore.unusedColorHex(in: store.items)
        store.items.append(item)
        selection = item.id
    }

    func duplicateSelection() {
        guard let index = store.items.firstIndex(where: { $0.id == selection }) else {
            return
        }
        var copy = store.items[index]
        copy.id = UUID()
        if copy.trimmedGroupName.isEmpty {
            copy.tabColorHex = LaunchItemStore.unusedColorHex(in: store.items)
        }
        store.items.insert(copy, at: index + 1)
        selection = copy.id
    }

    func removeSelection() {
        guard let index = store.items.firstIndex(where: { $0.id == selection }) else {
            return
        }
        store.items.remove(at: index)
        selection = store.items.isEmpty ? nil : store.items[min(index, store.items.count - 1)].id
    }
}

private struct LaunchItemEditorView: View {
    @ObservedObject var model: LaunchItemEditorModel
    @ObservedObject private var store: LaunchItemStore

    init(model: LaunchItemEditorModel) {
        self.model = model
        store = model.store
    }

    var body: some View {
        HStack(spacing: 0) {
            sidebar.frame(width: 200)
            Divider()
            if let index = store.items.firstIndex(where: { $0.id == model.selection }) {
                // Look the item up by id each time: its index changes when items move.
                LaunchItemForm(item: binding(for: store.items[index]),
                               colorHex: colorBinding(for: store.items[index]))
                    .id(store.items[index].id)
            } else {
                Text(LauncherStrings.emptyHint)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(40)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .frame(minWidth: 640, minHeight: 420)
    }

    private func binding(for item: LaunchItem) -> Binding<LaunchItem> {
        return Binding(get: {
            store.items.first { $0.id == item.id } ?? item
        }, set: { newValue in
            if let index = store.items.firstIndex(where: { $0.id == item.id }) {
                store.items[index] = newValue
            }
        })
    }

    private func colorBinding(for item: LaunchItem) -> Binding<String> {
        return Binding(get: {
            LaunchGroup(of: item, in: store.items).colorHex
        }, set: { hex in
            store.setColorHex(hex, ofGroupOf: item)
        })
    }

    private var sidebar: some View {
        VStack(spacing: 0) {
            SwiftUI.List(selection: $model.selection) {
                ForEach(store.items) { item in
                    Label {
                        Text(item.displayName)
                    } icon: {
                        Image(systemName: item.symbolName)
                            .foregroundColor(Color(nsColor: LaunchGroup(of: item, in: store.items).color ?? .systemGray))
                    }
                    .tag(item.id)
                }
                .onMove { store.items.move(fromOffsets: $0, toOffset: $1) }
            }
            Divider()
            HStack(spacing: 2) {
                button(.plus, LauncherStrings.addItem) { model.add() }
                button(.minus, LauncherStrings.removeItem) { model.removeSelection() }
                    .disabled(model.selection == nil)
                button(.plusSquareOnSquare, LauncherStrings.duplicateItem) { model.duplicateSelection() }
                    .disabled(model.selection == nil)
                Spacer()
            }
            .padding(6)
        }
    }

    private func button(_ symbol: SFSymbol, _ help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol.rawValue).frame(width: 22, height: 18)
        }
        .buttonStyle(.borderless)
        .help(help)
        .accessibilityLabel(help)
    }
}

private struct LaunchItemForm: View {
    @Binding var item: LaunchItem
    @Binding var colorHex: String

    private static let symbolNames = [
        "terminal", "apple.terminal", "sparkles", "brain", "bubble.left", "person", "building.2",
        "hammer", "wrench.and.screwdriver", "play", "server.rack", "network", "globe", "cloud",
        "externaldrive", "doc.text", "folder", "ladybug", "chart.bar", "bolt", "star", "heart"
    ]

    var body: some View {
        Form {
            Section {
                TextField(LauncherStrings.name, text: $item.name)
                Picker(LauncherStrings.icon, selection: $item.symbolName) {
                    ForEach(Self.symbolNames, id: \.self) { name in
                        Image(systemName: name).tag(name)
                    }
                }
                ColorPicker(LauncherStrings.tabColor, selection: Binding(get: {
                    Color(nsColor: NSColor(fromHexString: colorHex) ?? .systemGray)
                }, set: { color in
                    colorHex = NSColor(color).hex
                }), supportsOpacity: false)
                TextField(LauncherStrings.group, text: $item.groupName, prompt: Text(item.displayName))
            } footer: {
                footer(LauncherStrings.groupFooter)
            }
            Section {
                HStack(alignment: .firstTextBaseline) {
                    TextField(LauncherStrings.command,
                              text: $item.command,
                              prompt: Text(LauncherStrings.commandPrompt),
                              axis: .vertical)
                        .lineLimit(1...5)
                        .font(.system(.body, design: .monospaced))
                    Button(LauncherStrings.chooseFile, action: chooseProgram)
                }
                Picker(LauncherStrings.folder, selection: $item.folderMode) {
                    Text(LauncherStrings.folderAsk).tag(LaunchItem.FolderMode.ask)
                    Text(LauncherStrings.folderFixed).tag(LaunchItem.FolderMode.fixed)
                    Text(LauncherStrings.folderHome).tag(LaunchItem.FolderMode.home)
                }
                if item.folderMode == .fixed {
                    HStack {
                        TextField(LauncherStrings.path, text: $item.folderPath)
                        Button(LauncherStrings.chooseFolder, action: chooseFolder)
                    }
                }
            } footer: {
                footer(LauncherStrings.commandFooter)
            }
            Section(LauncherStrings.variants) {
                ForEach($item.variants) { $variant in
                    row(first: $variant.name, LauncherStrings.name,
                        second: $variant.arguments, LauncherStrings.variantArguments) {
                        item.variants.removeAll { $0.id == variant.id }
                    }
                }
                addButton(LauncherStrings.addVariant) { item.variants.append(.init()) }
            }
            Section(LauncherStrings.environment) {
                ForEach($item.environment) { $variable in
                    row(first: $variable.name, LauncherStrings.name,
                        second: $variable.value, LauncherStrings.value) {
                        item.environment.removeAll { $0.id == variable.id }
                    }
                }
                addButton(LauncherStrings.addVariable) { item.environment.append(.init()) }
            }
        }
        .formStyle(.grouped)
    }

    // MARK: - Pieces

    private func footer(_ text: String) -> some View {
        Text(text)
            .font(.callout)
            .foregroundColor(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func addButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: SFSymbol.plus.rawValue)
        }
        .buttonStyle(.borderless)
    }

    private func row(first: Binding<String>, _ firstLabel: String,
                     second: Binding<String>, _ secondLabel: String,
                     remove: @escaping () -> Void) -> some View {
        HStack {
            TextField(firstLabel, text: first, prompt: Text(firstLabel))
                .frame(maxWidth: 170)
            TextField(secondLabel, text: second, prompt: Text(secondLabel))
                .font(.system(.body, design: .monospaced))
            Button(action: remove) {
                Image(systemName: SFSymbol.minusCircle.rawValue)
            }
            .buttonStyle(.borderless)
            .help(LauncherStrings.remove)
            .accessibilityLabel(LauncherStrings.remove)
        }
        .labelsHidden()
        .textFieldStyle(.roundedBorder)
    }

    // MARK: - Choosing files

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        if panel.runModal() == .OK, let url = panel.url {
            item.folderPath = (url.path as NSString).abbreviatingWithTildeInPath
        }
    }

    /// Scripts and command-line programs run in the tab. An app opens beside it.
    private func chooseProgram() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        guard panel.runModal() == .OK, let url = panel.url else {
            return
        }
        let path = (url.path as NSString).withEscapedShellCharacters(includingNewlines: true)
        let isApp = (try? url.resourceValues(forKeys: [.contentTypeKey]))?.contentType?.conforms(to: .application) ?? false
        item.command = isApp ? "open -a \(path)" : path
        if item.name.isEmpty || item.name == LauncherStrings.untitledItem {
            item.name = url.deletingPathExtension().lastPathComponent
        }
    }
}

private extension NSColor {
    /// Rounds through sRGB, so any color the picker returns can be stored.
    var hex: String {
        return usingColorSpace(.sRGB)?.srgbHexString() ?? ""
    }
}
