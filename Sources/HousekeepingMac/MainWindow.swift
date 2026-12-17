import AppKit
import HousekeepingCore
import SwiftUI

/// Full list: categories in the sidebar, items of the selected one in a table.
struct MainWindow: View {
    static let id = "main"

    @Bindable var model: AppModel

    var body: some View {
        NavigationSplitView {
            List(selection: $model.selectedRuleID) {
                Section {
                    ForEach(model.groups, id: \.rule.id) { group in
                        SidebarRow(rule: group.rule, bytes: group.bytes)
                            .tag(group.rule.id)
                            .contextMenu {
                                Button("Ignore This Category") { model.ignore(group.rule) }
                            }
                    }
                } header: {
                    Text("Can be removed: \(ByteFormat.string(model.recoverableBytes))")
                }
                if !model.blockedRules.isEmpty {
                    Section("Needs Full Disk Access") {
                        ForEach(model.blockedRules) { rule in
                            Label(rule.title, systemImage: rule.symbol)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 220, ideal: 260, max: 340)
        } detail: {
            if let group = model.groups.first(where: { $0.rule.id == model.selectedRuleID }) {
                CategoryDetail(model: model, rule: group.rule, findings: group.findings)
                    .id(group.rule.id)
            } else if !model.blockedRules.isEmpty, model.groups.isEmpty {
                AccessNotice(rules: model.blockedRules).padding().frame(maxWidth: 420)
            } else {
                ContentUnavailableView(
                    model.isScanning ? "Scanning…" : "Select a category",
                    systemImage: model.isScanning ? "magnifyingglass" : "sidebar.left"
                )
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    Task { await model.scan() }
                } label: {
                    Label("Scan Now", systemImage: "arrow.clockwise")
                }
                .keyboardShortcut("r")
                .disabled(model.isScanning)
                .help("Scan now (⌘R)")
            }
        }
        .navigationTitle("Housekeeping")
        .onAppear { model.selectedRuleID = model.selectedRuleID ?? model.groups.first?.rule.id }
        .onChange(of: model.groups.map(\.rule.id)) { _, ids in
            if model.selectedRuleID.map(ids.contains) != true { model.selectedRuleID = ids.first }
        }
    }
}

private struct SidebarRow: View {
    let rule: Rule
    let bytes: Int64

    var body: some View {
        HStack {
            Label(rule.title, systemImage: rule.symbol)
            Spacer()
            Text(ByteFormat.string(bytes))
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct CategoryDetail: View {
    let model: AppModel
    let rule: Rule
    let findings: [Finding]

    @State private var selection = Set<Finding.ID>()
    @State private var sortOrder = [KeyPathComparator(\Finding.bytes, order: .reverse)]
    @State private var pendingTrash: [Finding] = []
    @State private var failedCount = 0
    @State private var pendingDocker: [Finding] = []
    @State private var dockerFailed = 0
    @State private var confirmEmptyTrash = false
    @State private var emptyTrashFailed = false

    private var isTrash: Bool { rule.id == RuleCatalog.trash.id }

    private var sorted: [Finding] { findings.sorted(using: sortOrder) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header.padding(20)
            Divider()
            table
        }
        .toolbar {
            if DockerProbe.canRemove(rule) {
                ToolbarItem {
                    Button {
                        pendingDocker = findings.filter { selection.contains($0.id) }
                    } label: {
                        Label("Remove", systemImage: "trash")
                    }
                    .keyboardShortcut(.delete, modifiers: .command)
                    .disabled(model.dockerProgress != nil || selection.isEmpty)
                    .help("Remove the selected items from Docker (⌘⌫). Select All with ⌘A.")
                }
            }
            if isTrash {
                ToolbarItem {
                    Button {
                        confirmEmptyTrash = true
                    } label: {
                        Label("Empty Trash", systemImage: "trash.slash")
                    }
                    .disabled(model.isEmptyingTrash)
                    .help("Ask the Finder to empty the Trash")
                }
            } else if !rule.paths.isEmpty {
            ToolbarItem {
                Button {
                    pendingTrash = findings.filter { selection.contains($0.id) }
                } label: {
                    Label("Move to Trash", systemImage: "trash")
                }
                .keyboardShortcut(.delete, modifiers: .command)
                .disabled(!rule.allowsMoveToTrash || selection.isEmpty)
                .help(rule.allowsMoveToTrash ? "Move selected items to the Trash (⌘⌫)" : "Items in this category are not moved by Housekeeping")
            }
            }
        }
        .confirmationDialog(
            trashTitle,
            isPresented: Binding(get: { !pendingTrash.isEmpty }, set: { if !$0 { pendingTrash = [] } })
        ) {
            // Cancel is the default (Return). No .destructive role: its red label is hard to read on macOS; the wording says what happens.
            Button("Cancel", role: .cancel) {}.keyboardShortcut(.defaultAction)
            Button("Move to Trash") {
                failedCount = model.moveToTrash(pendingTrash).count
                selection = []
                pendingTrash = []
            }
        } message: {
            Text(rule.safety == .caution
                ? "These are your own files and may be your only copy. You can put them back from the Trash until you empty it."
                : "You can put them back from the Trash. The space is freed when you empty the Trash.")
        }
        .confirmationDialog(
            "Remove \(pendingDocker.count) item(s), \(ByteFormat.string(pendingDocker.reduce(0) { $0 + $1.bytes })), from Docker?",
            isPresented: Binding(get: { !pendingDocker.isEmpty }, set: { if !$0 { pendingDocker = [] } })
        ) {
            Button("Cancel", role: .cancel) {}.keyboardShortcut(.defaultAction)
            Button("Remove") {
                let items = pendingDocker
                selection = []
                Task { dockerFailed = await model.dockerRemove(items).count }
            }
        } message: {
            Text("Only the selected items are removed. \(rule.sideEffect) This cannot be undone: Docker removes them, not the Trash.")
        }
        .confirmationDialog(
            "Permanently erase \(findings.count) item(s), \(ByteFormat.string(findings.reduce(0) { $0 + $1.bytes })), in the Trash?",
            isPresented: $confirmEmptyTrash
        ) {
            Button("Cancel", role: .cancel) {}.keyboardShortcut(.defaultAction)
            Button("Empty Trash") {
                Task { emptyTrashFailed = !(await model.emptyTrash()) }
            }
        } message: {
            Text("The Finder empties the whole Trash. This cannot be undone.")
        }
        .alert("The Trash was not emptied", isPresented: $emptyTrashFailed) {} message: {
            Text("Allow Housekeeping to control the Finder in System Settings > Privacy & Security > Automation, or empty the Trash from the Finder.")
        }
        .alert(
            "Docker did not remove \(dockerFailed) item(s)",
            isPresented: Binding(get: { dockerFailed > 0 }, set: { if !$0 { dockerFailed = 0 } })
        ) {} message: {
            Text("They may be in use, or Docker is not running. They stay in the list.")
        }
        .alert(
            "\(failedCount) item(s) could not be moved to the Trash",
            isPresented: Binding(get: { failedCount > 0 }, set: { if !$0 { failedCount = 0 } })
        ) {} message: {
            Text("They may be in use or protected. Use Show in Finder to check.")
        }
    }

    private var trashTitle: String {
        let bytes = pendingTrash.reduce(0) { $0 + $1.bytes }
        return "Move \(pendingTrash.count) item(s), \(ByteFormat.string(bytes)), to the Trash?"
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: rule.symbol)
                .font(.title2)
                .foregroundStyle(.tint)
                .frame(width: 44, height: 44)
                .background(.tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 6) {
                Text(rule.title).font(.title2.weight(.semibold))
                SafetyTag(level: rule.safety)
                Text(rule.sideEffect)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                if let command = rule.suggestedCommand {
                    CommandRow(command: command).frame(maxWidth: 420)
                }
                if isTrash {
                    if model.isEmptyingTrash {
                        ProgressView("Emptying the Trash…").controlSize(.small)
                    } else {
                        Button("Empty Trash…") { confirmEmptyTrash = true }
                    }
                }
                if DockerProbe.canRemove(rule) {
                    if let progress = model.dockerProgress {
                        ProgressView("Removing \(progress.done) of \(progress.total)…",
                                     value: Double(progress.done), total: Double(progress.total))
                            .frame(maxWidth: 320)
                    } else {
                        Text("Select items below (⌘A for all), then Remove.")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                    }
                }
                HStack(spacing: 12) {
                    ForEach(rule.sources, id: \.url) { Link($0.title, destination: $0.url) }
                }
                .font(.caption)
            }
        }
    }

    private var table: some View {
        Table(sorted, selection: $selection, sortOrder: $sortOrder) {
            TableColumn("Name", value: \.displayName) { finding in
                Text(finding.displayName)
                    .help(finding.url.path(percentEncoded: false))
            }
            TableColumn("Last Used", value: \.sortDate) { finding in
                if let date = finding.lastModified {
                    Text(date, format: .relative(presentation: .named))
                        .foregroundStyle(.secondary)
                }
            }
            .width(min: 100, ideal: 140)
            TableColumn("Size", value: \.bytes) { finding in
                Text(ByteFormat.string(finding.bytes))
                    .monospacedDigit()
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .width(min: 70, ideal: 90)
        }
        .contextMenu(forSelectionType: Finding.ID.self) { ids in
            let items = findings.filter { ids.contains($0.id) }
            Button("Show in Finder") {
                NSWorkspace.shared.activateFileViewerSelecting(items.map(\.revealURL))
            }
            Button("Copy Path") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(
                    items.map { $0.url.path(percentEncoded: false) }.joined(separator: "\n"),
                    forType: .string
                )
            }
            Button(items.count == 1 ? "Ignore" : "Ignore \(items.count) Items") {
                model.ignore(items)
                selection.subtract(ids)
            }
            if rule.allowsMoveToTrash {
                Divider()
                Button("Move to Trash…") { pendingTrash = items }
            }
            if DockerProbe.canRemove(rule) {
                Divider()
                Button("Remove from Docker…") { pendingDocker = items }
                    .disabled(model.dockerProgress != nil)
            }
        } primaryAction: { ids in
            NSWorkspace.shared.activateFileViewerSelecting(findings.filter { ids.contains($0.id) }.map(\.revealURL))
        }
    }
}

extension Finding {
    /// Docker items are not files: show Docker's data folder instead.
    var revealURL: URL { FileManager.default.fileExists(atPath: url.path) ? url : url.deletingLastPathComponent() }
}

private extension Finding {
    var displayName: String { label ?? url.lastPathComponent }
    var sortDate: Date { lastModified ?? .distantPast }
}
