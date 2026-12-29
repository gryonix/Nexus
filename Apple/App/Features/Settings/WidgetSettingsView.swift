#if !os(tvOS)
import SwiftUI
import VPNTunnel
import WidgetKit

/// The widgets' look, refresh and a live preview
struct WidgetSettingsView: View {
    @State private var style = WidgetStyleStore().read()
    @AppStorage(WidgetStyleSettings.followsIconKey) private var followsIcon = true
    @AppStorage(NotifyPreferences.Key.widgetMinutes) private var serverMinutes = 60
    @State private var serverMinutesChanged = false
    @State private var entry = WidgetSnapshotReader.entry()

    var body: some View {
        CardList {
            WidgetPreviewStrip(style: style, snapshot: previewSnapshot)
            lookSection
            refreshSection
            Section {
                Button("Refresh widgets now", systemImage: "arrow.clockwise") {
                    WidgetCenter.shared.reloadAllTimelines()
                }
                .rowActionButtonStyle()
            }
        }
        .screenTitle("Widgets")
        .onChange(of: style) { _, new in WidgetStyleSettings.save(new) }
        .onChange(of: followsIcon) { _, follows in
            if follows { style.accent = WidgetStyleSettings.iconAccent() }
        }
        .onChange(of: serverMinutes) { serverMinutesChanged = true }
        .onDisappear {
            guard serverMinutesChanged else { return }
            serverMinutesChanged = false
            NotifyFleetSync.shared.syncAll()
        }
    }

    /// This device's readings, or the example when it has none
    private var previewSnapshot: FleetSnapshot {
        guard let snapshot = entry.snapshot, snapshot.servers.contains(where: { $0.metrics != nil }) else {
            return .placeholder
        }
        return snapshot
    }

    private var lookSection: some View {
        Section {
            Picker("Background", selection: $style.background) {
                Text("Tinted").tag(WidgetStyle.Background.tinted)
                Text("Plain").tag(WidgetStyle.Background.plain)
                Text("Dark").tag(WidgetStyle.Background.dark)
            }
            Toggle("Colour of the app icon", isOn: $followsIcon)
            if !followsIcon {
                WidgetAccentPicker(accent: $style.accent)
            }
            Toggle("Show when the numbers were read", isOn: $style.showsUpdated)
            Toggle("Show the machine's name", isOn: $style.showsMachine)
        } header: {
            Text("Look")
        }
    }

    private var refreshSection: some View {
        Section {
            Picker("Servers send readings", selection: $serverMinutes) {
                ForEach(NotifyPreferences.widgetMinuteChoices, id: \.self) { minutes in
                    Text(verbatim: NotificationSettingsView.spelled(minutes: minutes)).tag(minutes)
                }
            }
            Picker("Widgets reread", selection: $style.rereadMinutes) {
                ForEach(WidgetStyle.rereadChoices, id: \.self) { minutes in
                    Text(verbatim: NotificationSettingsView.spelled(minutes: minutes)).tag(minutes)
                }
            }
        } header: {
            InfoSectionHeader(title: "Refresh") {
                Text("How often each server sends fresh readings to the widgets on this device. It needs gryonixPush, and the system may deliver them less often to save battery.")
                Text("Widgets reread what the app and the servers have already shared at this interval; opening the app refreshes them at once.")
                    .foregroundStyle(.secondary)
            }
        }
    }
}

/// The twelve icon colours as swatches
private struct WidgetAccentPicker: View {
    @Binding var accent: String

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(AppIconChoice.allCases) { choice in
                    let name = WidgetStyleSettings.accentName(choice)
                    Button {
                        accent = name
                    } label: {
                        Circle()
                            .fill(WidgetPalette.accent(name))
                            .frame(width: 28, height: 28)
                            .overlay(Circle().strokeBorder(.primary, lineWidth: accent == name ? 2.5 : 0))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text(choice.title))
                }
            }
            .padding(.vertical, 4)
        }
    }
}

/// Three widgets drawn in the chosen style
private struct WidgetPreviewStrip: View {
    let style: WidgetStyle
    let snapshot: FleetSnapshot

    var body: some View {
        Section {
            VStack(spacing: 14) {
                HStack(spacing: 14) {
                    tile(ServerMetricsWidgetView(entry: serverEntry, familyOverride: .systemSmall), wide: false)
                    tile(QuickActionsWidgetView(entry: fleetEntry, familyOverride: .systemSmall), wide: false)
                }
                tile(FleetHealthWidgetView(entry: fleetEntry, familyOverride: .systemMedium), wide: true)
                tile(ServerMetricsWidgetView(entry: serverEntry, familyOverride: .systemMedium), wide: true)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
            .id(style)
        } header: {
            Text("Preview")
        }
    }

    private var serverEntry: ServerMetricsEntry {
        ServerMetricsEntry(date: Date(), server: snapshot.servers.first { $0.metrics != nil }, available: true)
    }

    private var fleetEntry: FleetEntry {
        FleetEntry(date: Date(), snapshot: snapshot, available: true)
    }

    private func tile(_ content: some View, wide: Bool) -> some View {
        content
            .padding(14)
            .frame(width: wide ? 330 : 158, height: 158, alignment: .topLeading)
            .background(WidgetBackdrop(style: style))
            .environment(\.colorScheme, style.background == .dark ? .dark : colorScheme)
            .tint(WidgetPalette.accent(style.accent))
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .allowsHitTesting(false)
    }

    @Environment(\.colorScheme) private var colorScheme
}

/// Saving the style, and keeping its accent with the icon
enum WidgetStyleSettings {
    static let followsIconKey = "widgets.accentFollowsIcon"

    static func accentName(_ choice: AppIconChoice) -> String {
        choice == .default ? "Blue" : choice.rawValue.capitalized
    }

    static func iconAccent() -> String { accentName(AppIconSettings.storedChoice()) }

    static func save(_ style: WidgetStyle) {
        WidgetStyleStore().write(style)
        WidgetCenter.shared.reloadAllTimelines()
    }

    /// Repaints the widgets after the icon changed
    static func followIcon() {
        let follows = UserDefaults.standard.object(forKey: followsIconKey) as? Bool ?? true
        var style = WidgetStyleStore().read()
        guard follows, style.accent != iconAccent() else { return }
        style.accent = iconAccent()
        save(style)
    }
}
#endif
