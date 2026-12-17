import AppKit
import HousekeepingCore
import SwiftUI

struct MenuContentView: View {
    let model: AppModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(spacing: 0) {
            SummaryHeader(model: model)
                .padding(16)
            Divider()
            if !model.blockedRules.isEmpty {
                AccessNotice(rules: model.blockedRules)
                    .padding([.horizontal, .top], 12)
            }
            content
            Divider()
            footer
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
        }
        .frame(width: 400)
        // Free space changes without a scan (Trash emptied, Docker's disk shrinking later).
        .onAppear { model.refreshDisk() }
        .animation(reduceMotion ? nil : .snappy, value: model.findings)
    }

    @ViewBuilder private var content: some View {
        if model.groups.isEmpty {
            VStack(spacing: 8) {
                Image(systemName: model.isScanning ? "magnifyingglass" : "checkmark.seal")
                    .font(.largeTitle)
                    .foregroundStyle(.secondary)
                Text(model.isScanning ? "Looking for things to clean up…" : "All clear")
                    .font(.headline)
                if !model.isScanning {
                    Text("Nothing worth removing right now.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 32)
        } else {
            // A ScrollView's ideal height is near zero, so it only takes over when the list overflows.
            ViewThatFits(in: .vertical) {
                categories
                ScrollView { categories }
            }
            .frame(maxHeight: 440)
        }
    }

    private var categories: some View {
        VStack(spacing: 8) {
            ForEach(model.groups, id: \.rule.id) { group in
                CategoryCard(rule: group.rule, findings: group.findings, bytes: group.bytes) {
                    model.selectedRuleID = group.rule.id
                    openWindow(id: MainWindow.id)
                }
            }
        }
        .padding(12)
    }

    private var footer: some View {
        HStack(spacing: 12) {
            Group {
                if model.isScanning {
                    ProgressView().controlSize(.small)
                    Text("Scanning…")
                } else if let lastScan = model.lastScan {
                    Text("Updated \(lastScan, format: .relative(presentation: .named))")
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)

            Spacer()

            Button("Open Housekeeping") {
                openWindow(id: MainWindow.id)
            }
            .keyboardShortcut("o")

            SettingsLink { Text("Settings…") }
                .keyboardShortcut(",")

            Button {
                Task { await model.scan() }
            } label: {
                Label("Scan Now", systemImage: "arrow.clockwise")
            }
            .keyboardShortcut("r")
            .disabled(model.isScanning)

            Button("Quit") { NSApp.terminate(nil) }
                .keyboardShortcut("q")
        }
        .controlSize(.small)
    }
}

// MARK: - Summary

private struct SummaryHeader: View {
    let model: AppModel

    var body: some View {
        HStack(spacing: 16) {
            DiskRing(fraction: model.disk?.usedFraction ?? 0)
                .frame(width: 56, height: 56)

            VStack(alignment: .leading, spacing: 2) {
                Text("Can be removed")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(ByteFormat.string(model.recoverableBytes))
                    .font(.system(.title, design: .rounded).weight(.semibold))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                if let disk = model.disk {
                    Text("\(ByteFormat.string(disk.availableBytes)) available of \(ByteFormat.string(disk.totalBytes))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
        .help("Housekeeping only lists items. It never deletes anything.")
    }
}

private struct DiskRing: View {
    let fraction: Double

    var body: some View {
        ZStack {
            Circle().stroke(.quaternary, lineWidth: 6)
            Circle()
                .trim(from: 0, to: fraction)
                .stroke(tint, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text(fraction, format: .percent.precision(.fractionLength(0)))
                .font(.caption.weight(.semibold))
                .monospacedDigit()
        }
        .accessibilityLabel("Disk \(Int(fraction * 100)) percent used")
    }

    /// The ring turns warm only when the disk is actually getting full.
    private var tint: Color {
        switch fraction {
        case ..<0.8: .accentColor
        case ..<0.9: .orange
        default: .red
        }
    }
}

// MARK: - Categories

private struct CategoryCard: View {
    let rule: Rule
    let findings: [Finding]
    let bytes: Int64
    /// Opens this category in the main window, where cleaning is confirmed.
    let openInWindow: () -> Void
    @State private var expanded = false
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.snappy) { expanded.toggle() }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: rule.symbol)
                        .font(.body.weight(.medium))
                        .foregroundStyle(.tint)
                        .frame(width: 28, height: 28)
                        .background(.tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 7))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(rule.title).font(.body.weight(.medium))
                        SafetyTag(level: rule.safety)
                    }
                    Spacer()
                    Text(ByteFormat.string(bytes))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .rotationEffect(.degrees(expanded ? 90 : 0))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .padding(10)
            .accessibilityLabel("\(rule.title), \(ByteFormat.string(bytes)), \(SafetyTag.title(rule.safety))")
            .accessibilityHint(expanded ? "Collapse" : "Expand")

            if expanded {
                VStack(alignment: .leading, spacing: 2) {
                    Text(rule.sideEffect)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, 6)
                        .padding(.bottom, 4)
                    if let command = rule.suggestedCommand {
                        CommandRow(command: command)
                    }
                    if DockerProbe.canRemove(rule) || rule.id == RuleCatalog.trash.id {
                        Button(rule.id == RuleCatalog.trash.id ? "Empty Trash…" : "Choose Items to Remove…", action: openInWindow)
                            .controlSize(.small)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 4)
                    }
                    ForEach(findings.sorted { $0.bytes > $1.bytes }.prefix(10)) { FindingRow(finding: $0) }
                    if findings.count > 10 {
                        Button("\(findings.count - 10) more in the window…", action: openInWindow)
                            .buttonStyle(.link)
                            .font(.caption)
                            .padding(.horizontal, 6)
                    }
                    ForEach(rule.sources, id: \.url) { source in
                        Link(source.title, destination: source.url)
                            .font(.caption2)
                            .padding(.horizontal, 6)
                            .padding(.top, 4)
                    }
                }
                .padding([.horizontal, .bottom], 8)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.primary.opacity(contrast == .increased ? 0.1 : 0.04))
        )
    }
}

private struct FindingRow: View {
    let finding: Finding
    @State private var hovered = false

    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(finding.label ?? finding.url.lastPathComponent)
                    .lineLimit(1)
                    .truncationMode(.middle)
                if let modified = finding.lastModified {
                    Text("Last used \(modified, format: .relative(presentation: .named))")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Text(ByteFormat.string(finding.bytes))
                .monospacedDigit()
                .foregroundStyle(.secondary)
            Button(action: reveal) {
                Image(systemName: "arrow.up.forward.square")
            }
            .buttonStyle(.borderless)
            .opacity(hovered ? 1 : 0)
            .help("Show in Finder")
            .accessibilityLabel("Show \(finding.label ?? finding.url.lastPathComponent) in Finder")
        }
        .font(.callout)
        .padding(.horizontal, 6)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 6).fill(hovered ? Color.primary.opacity(0.06) : .clear)
        )
        .onHover { hovered = $0 }
        .help(finding.url.path(percentEncoded: false))
        .contextMenu {
            Button("Show in Finder", action: reveal)
            Button("Copy Path") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(finding.url.path(percentEncoded: false), forType: .string)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAction(named: "Show in Finder", reveal)
    }

    private func reveal() {
        NSWorkspace.shared.activateFileViewerSelecting([finding.revealURL])
    }
}

/// Explains which categories were skipped and how to unlock them.
struct AccessNotice: View {
    let rules: [Rule]

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "lock.shield")
                .font(.title3)
                .foregroundStyle(.tint)
            VStack(alignment: .leading, spacing: 4) {
                Text("Full Disk Access needed")
                    .font(.callout.weight(.medium))
                Text("To check \(rules.map(\.title).formatted(.list(type: .and))). Housekeeping only reads sizes and dates, never file contents.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button("Open Privacy Settings") {
                    NSWorkspace.shared.open(FullDiskAccess.settingsURL)
                }
                .controlSize(.small)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.accentColor.opacity(0.08)))
        .accessibilityElement(children: .combine)
    }
}

/// The official cleanup command, to copy and run yourself. The app never runs it.
struct CommandRow: View {
    let command: String

    var body: some View {
        HStack {
            Text(command)
                .font(.system(.caption, design: .monospaced))
                .textSelection(.enabled)
            Spacer()
            Button {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(command, forType: .string)
            } label: {
                Image(systemName: "doc.on.doc")
            }
            .buttonStyle(.borderless)
            .help("Copy command")
            .accessibilityLabel("Copy command \(command)")
        }
        .padding(6)
        .background(RoundedRectangle(cornerRadius: 6).fill(Color.primary.opacity(0.06)))
        .padding(.bottom, 4)
    }
}

/// Safety is always spelled out, never shown by color alone.
struct SafetyTag: View {
    let level: SafetyLevel

    var body: some View {
        Label(Self.title(level), systemImage: symbol)
            .font(.caption2.weight(.medium))
            .foregroundStyle(color)
            .labelStyle(.titleAndIcon)
    }

    static func title(_ level: SafetyLevel) -> String {
        switch level {
        case .safe: "Safe to remove"
        case .review: "Review first"
        case .caution: "May hold your data"
        }
    }

    private var symbol: String {
        switch level {
        case .safe: "checkmark.circle.fill"
        case .review: "eye.circle.fill"
        case .caution: "exclamationmark.triangle.fill"
        }
    }

    private var color: Color {
        switch level {
        case .safe: .green
        case .review: .orange
        case .caution: .red
        }
    }
}

enum ByteFormat {
    static func string(_ bytes: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }
}
