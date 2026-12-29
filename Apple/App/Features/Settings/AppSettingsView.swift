import ServerControl
import ServiceCatalog
import SwiftUI
#if os(iOS) || os(tvOS)
import UIKit
#endif

/// "Settings" tab root
struct AppSettingsView: View {
    @State private var path = NavigationPath()
    private let navigator = AppNavigator.shared
    @Environment(\.openURL) private var openURL
    @ObservedObject private var modules = ModuleSettings.shared
    @State private var searchText = ""

    var body: some View {
        NavigationStack(path: $path) {
            navigation(form)
                .searchable(text: $searchText, prompt: Text("Search settings"))
        }
    }

    private var form: some View {
        Form {
            if searchText.trimmingCharacters(in: .whitespaces).isEmpty {
                LicenseSettingsSection()
                generalSection
                networkSection
                platformSections
                aboutSections
            } else {
                SettingsSearchResults(query: searchText)
            }
        }
    }

    @ViewBuilder
    private var generalSection: some View {
        Section {
            PaneLink {
                AppearanceSettingsView()
            } label: {
                Label("Appearance", systemImage: "paintbrush")
            }
            PaneLink {
                SoundsAndHapticsView()
            } label: {
                Label("Sounds and haptics", systemImage: "speaker.wave.2")
            }
            #if !os(tvOS)
            PaneLink {
                WidgetSettingsView()
            } label: {
                Label("Widgets", systemImage: "square.grid.2x2")
            }
            #endif
            #if os(iOS)
            PaneLink {
                LiveActivitySettingsView()
            } label: {
                Label(DynamicIsland.settingsTitle,
                      systemImage: DynamicIsland.isOnThisDevice ? "platter.filled.top.iphone" : "ipad")
            }
            #endif
            PaneLink {
                NotificationSettingsView()
            } label: {
                Label("Push notifications", systemImage: "bell.badge")
            }
            systemSettingsRow
        } header: {
            Text("General")
        }
        Section {
            PaneLink {
                SecuritySettingsView()
            } label: {
                Label("Security", systemImage: "lock.shield")
            }
            PaneLink {
                HomeSitesCertificateView()
            } label: {
                Label("Home sites certificate", systemImage: "checkmark.seal")
            }
            PaneLink {
                CloudSyncSettingsView()
            } label: {
                Label("iCloud sync", systemImage: "icloud")
            }
        } header: {
            Text("Security and sync")
        }
        Section {
            PaneLink {
                ModulesSettingsView()
            } label: {
                Label("Modules", systemImage: "puzzlepiece.extension")
            }
            if modules.isOn(.scripts) {
                PaneLink {
                    ScriptsView()
                } label: {
                    Label("Scripts", systemImage: "terminal")
                }
            }
            #if os(iOS)
            PaneLink {
                AppleTVSettingsView()
            } label: {
                Label("Apple TV", systemImage: "appletv")
            }
            #endif
        } header: {
            Text("Features")
        }
    }

    /// The phone's own settings for this app
    @ViewBuilder
    private var systemSettingsRow: some View {
        #if os(iOS) || os(tvOS)
        Button {
            if let url = URL(string: UIApplication.openSettingsURLString) {
                openURL(url)
            }
        } label: {
            Label("App System Settings", systemImage: "gear")
        }
        .rowActionButtonStyle()
        .infoNote("App System Settings", "Language, notifications, Face ID and local network access for this app — the settings the phone owns rather than the app.")
        #endif
    }

    private var networkSection: some View {
        Section {
            PaneLink {
                DNSAPISettingsView().licenseLocked()
            } label: {
                Label("DNS API", systemImage: "cloud")
            }
            PaneLink {
                ProxySettingsView().licenseLocked()
            } label: {
                Label("Proxies", systemImage: "arrow.triangle.swap")
            }
        } header: {
            Text("Network")
        }
    }

    @ViewBuilder
    private var platformSections: some View {
        #if os(macOS)
        MenuBarSettingsSection()
        LaunchSettingsSection()
        #endif

        #if os(macOS)
        AppUpdateSection()
        #endif

        #if DEBUG
        Section {
            NavigationLink(value: SettingsPage.widgetGallery) {
                Label("Widget gallery", systemImage: "square.grid.2x2")
            }
        } footer: {
            Text(verbatim: "Debug builds only.")
        }
        #endif
    }

    @ViewBuilder
    private var aboutSections: some View {
        Section {
            PaneLink {
                AboutView()
            } label: {
                Label("About", systemImage: "info.circle")
            }
            Button {
                navigator.requestedTab = .servers
                AppTour.shared.start()
            } label: {
                Label("Take the tour", systemImage: "hand.point.up.left")
            }
            Link(destination: AppRelease.website) {
                Label("Website", systemImage: "globe")
            }
            Link(destination: AppRelease.sourceRepository) {
                Label {
                    Text(verbatim: "GitHub")
                } icon: {
                    Image(systemName: "chevron.left.forwardslash.chevron.right")
                }
            }
        }
    }

    private func navigation(_ base: some View) -> some View {
        base
            #if os(macOS)
            .groupedForm()
            .formRowButtons()
            .frame(minWidth: 420, minHeight: 300)
            #endif
            .bottomBarClearance()
            .screenTitle("Settings")
            .sectionToolbar(.settings)
            .navigationDestination(for: SettingsPage.self) { page in
                switch page {
                case .appearance: AppearanceSettingsView()
                case .proxies: ProxySettingsView().licenseLocked()
                case .sections: TabBarSettingsView()
                #if os(tvOS)
                case .widgets: EmptyView()
                #else
                case .widgets: WidgetSettingsView()
                #endif
                #if DEBUG
                case .cards: AppearanceCardsView()
                #if os(tvOS)
                case .widgetGallery: EmptyView()
                #else
                case .widgetGallery: WidgetGalleryView()
                #endif
                #endif
                }
            }
            .onReceive(navigator.$settingsPage.compactMap { $0 }) { page in
                open(page)
            }
            .task {
                if let page = navigator.settingsPage { open(page) }
            }
            #if DEBUG
            .task {
                if ProcessInfo.processInfo.environment["GRYONIXNEXUS_DEMO_OPEN_APPEARANCE"] != nil {
                    path.append(SettingsPage.appearance)
                }
                if ProcessInfo.processInfo.environment["GRYONIXNEXUS_DEMO_OPEN_CARDS"] != nil {
                    path.append(SettingsPage.cards)
                }
                if ProcessInfo.processInfo.environment["GRYONIXNEXUS_DEMO_OPEN_PROXIES"] != nil {
                    path.append(SettingsPage.proxies)
                }
                if ProcessInfo.processInfo.environment["GRYONIXNEXUS_DEMO_OPEN_WIDGETS"] != nil {
                    path.append(SettingsPage.widgetGallery)
                }
                if ProcessInfo.processInfo.environment["GRYONIXNEXUS_DEMO_OPEN_WIDGET_SETTINGS"] != nil {
                    path.append(SettingsPage.widgets)
                }
            }
            #endif
    }

    private func open(_ page: SettingsPage) {
        navigator.settingsPage = nil
        path.append(page)
    }

    enum SettingsPage: Hashable {
        case appearance
        case proxies
        case sections
        case widgets
        #if DEBUG
        case cards
        /// Every widget, drawn from this device's own snapshot
        case widgetGallery
        #endif
    }
}

struct AppearanceSettingsView: View {
    @AppStorage(AppAccentSettings.choiceKey)
    private var accentRaw = AppAccentSettings.storedChoice().rawValue
    @AppStorage(MetricsDisplaySettings.cardColumnsKey)
    private var cardColumnsRaw = ServerCardColumns.one.rawValue
    @AppStorage(ProblemSummaryMode.key) private var problemSummaryRaw = ""
    @AppStorage(ServerProblemCards.hiddenKey) private var hiddenTiles = ""
    @ObservedObject private var tabs = TabBarSettings.shared
    @ObservedObject private var metrics = MetricsPreferences.shared

    private var accent: AppAccentChoice { AppAccentChoice(rawValue: accentRaw) ?? .app }

    var body: some View {
        Form {
            Section {
                PaneLink {
                    AppearanceAppView()
                } label: {
                    pageRow("App", systemImage: "app.badge", value: Text(accent.title))
                }
            }
            Section {
                PaneLink {
                    TabBarSettingsView()
                } label: {
                    pageRow("Sections", systemImage: "square.grid.2x2",
                            value: Text(verbatim: "\(tabs.order.filter { !tabs.hidden.contains($0) }.count)/\(tabs.order.count)"))
                }
                #if os(iOS) || os(tvOS)
                if AppearanceBarsView.isOffered {
                    PaneLink {
                        AppearanceBarsView()
                    } label: {
                        Label("Bars", systemImage: "rectangle.bottomthird.inset.filled")
                    }
                }
                #endif
            }
            Section {
                PaneLink {
                    AppearanceProblemSummaryView()
                } label: {
                    pageRow("Problem summary", systemImage: "square.grid.4x3.fill",
                            value: Text(verbatim: AppearanceProblemSummaryView.summary(
                                mode: ProblemSummaryMode.stored(problemSummaryRaw),
                                hiddenRaw: hiddenTiles)))
                }
                PaneLink {
                    AppearanceCardsView()
                } label: {
                    pageRow("Server cards", systemImage: "rectangle.grid.1x2",
                            value: Text(MetricsDisplaySettings
                                .cardColumns(from: cardColumnsRaw).cardSize.localizedName))
                }
                PaneLink {
                    AppearanceServerScreenView()
                } label: {
                    pageRow("Server screen", systemImage: "square.stack.3d.up",
                            value: Text(ServiceGroupingChoice(
                                override: tabs.groupServicesByCategoryOverride).title))
                }
                PaneLink {
                    AppearanceChartsView()
                } label: {
                    pageRow("Metrics and charts", systemImage: "chart.xyaxis.line",
                            value: Text(verbatim: "\(metrics.offeredRanges.count)/\(HistoryRange.allCases.count) · \(metrics.offeredMetrics.count)/\(HistoryMetric.allCases.count)"))
                }
            }
        }
        #if os(macOS)
        .groupedForm()
        .formRowButtons()
        #endif
        .bottomBarClearance()
        .screenTitle("Appearance")
        .raisedNavigationTitle()
    }

    private func pageRow(_ title: LocalizedStringKey,
                         systemImage: String,
                         value: Text) -> some View {
        LabeledContent {
            value.foregroundStyle(.secondary)
        } label: {
            Label(title, systemImage: systemImage)
        }
    }
}

struct AppearanceAppView: View {
    var body: some View {
        Form {
            AppIconPicker()
            AppAccentPicker()
        }
        #if os(macOS)
        .groupedForm()
        .formRowButtons()
        #endif
        .bottomBarClearance()
        .screenTitle("App")
        .raisedNavigationTitle()
    }
}

#if os(iOS) || os(tvOS)
struct AppearanceBarsView: View {
    /// From iOS 26 the strips are Apple's glass bar
    static var isOffered: Bool {
        if #available(iOS 26.0, tvOS 26.0, *) { return false }
        return true
    }

    @ObservedObject private var tabs = TabBarSettings.shared

    var body: some View {
        Form {
            Section {
                WrappingPicker("Server groups", selection: $tabs.groupStripStyle) {
                    ForEach(BarStyle.allCases) { style in
                        Text(style.title).tag(style)
                    }
                }
                WrappingPicker("Metrics period", selection: $tabs.periodStripStyle) {
                    ForEach(BarStyle.allCases) { style in
                        Text(style.title).tag(style)
                    }
                }
            } header: {
                InfoSectionHeader("Bars", note: "This app's own bar scrolls and shows every section; Apple's divides the width evenly. Holding a group for its own menu — rename, delete, which servers are in it — works on either strip.")
            }
        }
        .bottomBarClearance()
        .screenTitle("Bars")
        .raisedNavigationTitle()
    }
}
#endif

struct AppearanceCardsView: View {
    @AppStorage(MetricsDisplaySettings.indicatorStyleKey)
    private var indicatorStyleRaw = MetricsIndicatorStyle.bars.rawValue
    @AppStorage(MetricsDisplaySettings.cardColumnsKey)
    private var cardColumnsRaw = ServerCardColumns.one.rawValue
    @AppStorage(MetricsDisplaySettings.cardDensityKey)
    private var densityRaw = CardDensity.large.rawValue
    @AppStorage(WakeButtonSettings.delayKey) private var wakeDelay = WakeButtonSettings.defaultDelay

    var body: some View {
        Form {
            cardsSection
            ConnectionSettingsSection()
            Section {
                WrappingPicker("Show after", selection: $wakeDelay) {
                    ForEach(WakeButtonSettings.delays, id: \.self) { seconds in
                        Text(verbatim: WakeButtonSettings.title(seconds)).tag(seconds)
                    }
                }
            } header: {
                InfoSectionHeader("Wake up", note: "A card offers Wake up once its machine at home has not answered for this long, and only while this device is on that machine's network.")
            }
        }
        #if os(macOS)
        .groupedForm()
        .formRowButtons()
        #endif
        .bottomBarClearance()
        .screenTitle("Server cards")
        .raisedNavigationTitle()
    }

    private var cardsSection: some View {
        Section {
            WrappingPicker("Default card size", selection: Binding(
                get: { MetricsDisplaySettings.cardColumns(from: cardColumnsRaw) },
                set: { cardColumnsRaw = $0.rawValue }
            )) {
                ForEach(ServerCardColumns.allCases) { columns in
                    Text(columns.cardSize.localizedName).tag(columns)
                }
            }
            WrappingPicker("Load indicator", selection: $indicatorStyleRaw) {
                Text("Bars").tag(MetricsIndicatorStyle.bars.rawValue)
                Text("Line").tag(MetricsIndicatorStyle.track.rawValue)
                Text("Rings").tag(MetricsIndicatorStyle.rings.rawValue)
                Text("Minimal").tag(MetricsIndicatorStyle.minimal.rawValue)
            }
            WrappingPicker("Card style", selection: Binding(
                get: { MetricsDisplaySettings.cardDensity(from: densityRaw) },
                set: { densityRaw = $0.rawValue }
            )) {
                ForEach(CardDensity.allCases) { density in
                    Text(density.title).tag(density)
                }
            }
        } header: {
            InfoSectionHeader("Server metric cards", note: "Half-width cards carry fewer numbers and share a row with each other. This is the starting size for every server; a single card can be resized from its own menu, and the load indicator can be overridden per server too.")
        }
    }
}

struct AppearanceChartsView: View {
    @AppStorage(MetricsDisplaySettings.historyInlineKey)
    private var historyInline = false
    @AppStorage(MetricsDisplaySettings.historyAutoScaleKey)
    private var historyAutoScale = true
    @AppStorage(MetricsDisplaySettings.collectOnOpenKey)
    private var collectOnOpen = true
    @ObservedObject private var metrics = MetricsPreferences.shared

    var body: some View {
        Form {
            Section {
                Toggle("Collect metrics when the app opens", isOn: $collectOnOpen)
            } footer: {
                Text("When off, servers are contacted only when you pull to refresh.")
            }
            Section {
                WrappingPicker("Metrics history", selection: $historyInline) {
                    Text("Separate screen").tag(false)
                    Text("Inline").tag(true)
                }
                WrappingPicker("Chart scale", selection: $historyAutoScale) {
                    Text("Auto").tag(true)
                    Text(verbatim: "0–100%").tag(false)
                }
            } header: {
                InfoSectionHeader("Charts", note: "Inline unfolds the history chart under the host instead of opening a separate screen. Auto fits the chart scale to the data, so small variations stay visible.")
            }

            Section {
                PaneLink {
                    OfferedRangesView()
                } label: {
                    LabeledContent("Periods") {
                        Text(verbatim: "\(metrics.offeredRanges.count)/\(HistoryRange.allCases.count)")
                            .foregroundStyle(.secondary)
                    }
                }
                PaneLink {
                    OfferedMetricsView()
                } label: {
                    LabeledContent("Metrics") {
                        Text(verbatim: "\(metrics.offeredMetrics.count)/\(HistoryMetric.allCases.count)")
                            .foregroundStyle(.secondary)
                    }
                }
            } header: {
                InfoSectionHeader("What the charts offer", note: "The periods on the slider under a chart, and the metrics in its menu. Nothing about how they are measured changes — this only decides what you are offered. At least one of each always stays on.")
            }
        }
        #if os(macOS)
        .groupedForm()
        .formRowButtons()
        #endif
        .bottomBarClearance()
        .screenTitle("Metrics and charts")
        .raisedNavigationTitle()
    }
}

struct AppearanceServerScreenView: View {
    var body: some View {
        ServerScreenSettingsForm(server: nil)
            #if os(macOS)
            .formRowButtons()
            #endif
            .screenTitle("Server screen")
            .raisedNavigationTitle()
    }
}

/// How the strip of server sections looks
struct ServerSectionStripRows: View {
    @ObservedObject private var tabs = TabBarSettings.shared

    var body: some View {
        WrappingPicker("Server section labels", selection: $tabs.sectionLabels) {
            ForEach(SectionLabels.allCases) { labels in
                Text(labels.title).tag(labels)
            }
        }
    }
}

/// How the server screen lists sites and services
struct ServerScreenListSection: View {
    @ObservedObject private var tabs = TabBarSettings.shared

    var body: some View {
        Section {
            Toggle("Collapsible sites list", isOn: $tabs.sitesCollapsible)
            WrappingPicker("Group services by category", selection: groupingChoice) {
                ForEach(ServiceGroupingChoice.allCases) { choice in
                    Text(choice.title).tag(choice)
                }
            }
        } header: {
            InfoSectionHeader("Sites and services", note: "The server screen lists every installed service's web address. With a full catalog that is a dozen links pushing the rest of the screen down — the first switch lets that section be folded away. Grouping files installed services under their category (Files, Media, VPN, …) instead of listing them one by one; on Automatic it turns itself on for a server that runs two or more services of the same kind, which is when a category header actually shortens the list.")
        }
    }
}

enum ServiceGroupingChoice: String, CaseIterable, Identifiable, Hashable {
    case automatic, always, never

    var id: String { rawValue }

    var title: LocalizedStringKey {
        switch self {
        case .automatic: return "Automatic"
        case .always: return "Always"
        case .never: return "Never"
        }
    }

    init(override: Bool?) {
        switch override {
        case .none: self = .automatic
        case .some(true): self = .always
        case .some(false): self = .never
        }
    }

    /// What this choice stores
    var override: Bool? {
        switch self {
        case .automatic: return nil
        case .always: return true
        case .never: return false
        }
    }
}

extension ServerScreenListSection {
    /// The stored override (`nil` = automatic) as a picker selection
    var groupingChoice: Binding<ServiceGroupingChoice> {
        Binding {
            ServiceGroupingChoice(override: tabs.groupServicesByCategoryOverride)
        } set: { choice in
            tabs.groupServicesByCategoryOverride = choice.override
        }
    }
}

#Preview {
    AppSettingsView()
}

/// When a card says No connection, and when it reconnects
struct ConnectionSettingsSection: View {
    @AppStorage(ConnectionSettings.silenceKey) private var silence = ConnectionSettings.defaultSilence
    @AppStorage(ConnectionSettings.reconnectKey) private var reconnect = ConnectionSettings.defaultReconnect

    var body: some View {
        Section {
            WheelRow(title: "No connection after", choices: choices(ConnectionSettings.silenceWheel, current: silence),
                     selection: $silence, text: Self.label)
            WheelRow(title: "Reconnect after", choices: choices(ConnectionSettings.reconnectWheel, current: reconnect),
                     selection: $reconnect, text: Self.label)
        } header: {
            InfoSectionHeader("Connection", note: "A card says No connection once its server has not answered for this long. After the longer wait the app opens a new connection; on a slow mobile network, longer waits are gentler on the server.")
        }
    }

    /// The wheel's waits, the stored one among them
    private func choices(_ offered: [Int], current: Int) -> [Int] {
        offered.contains(current) ? offered : (offered + [current]).sorted()
    }

    private static func label(_ seconds: Int) -> Text {
        seconds == 0 ? Text("Never") : Text(verbatim: ConnectionSettings.title(seconds))
    }
}
