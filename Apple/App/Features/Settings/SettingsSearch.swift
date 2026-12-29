import ServerControl
import ServiceCatalog
import SwiftUI

/// A settings page and the words that lead to it
struct SettingsSearchEntry: Identifiable {
    let title: String
    let systemImage: String
    var words: [String] = []
    let page: SettingsSearchPage

    var id: String { title }
}

/// Where a search result opens
enum SettingsSearchPage {
    case appearance, app, sections, bars, problemSummary, cards, serverScreen, charts
    case security, homeSites, modules, scripts, cloudSync, notifications, sounds, widgets, appleTV, dnsAPI, proxies, about
}

enum SettingsSearch {
    static let entries: [SettingsSearchEntry] = [
        .init(title: "Appearance", systemImage: "paintbrush", page: .appearance),
        .init(title: "App", systemImage: "app.badge", words: ["App icon", "Accent colour", "Icon"], page: .app),
        .init(title: "Sections", systemImage: "square.grid.2x2", words: ["Where things appear"], page: .sections),
        .init(title: "Bars", systemImage: "rectangle.bottomthird.inset.filled", page: .bars),
        .init(title: "Problem summary", systemImage: "square.grid.4x3.fill", page: .problemSummary),
        .init(title: "Server cards", systemImage: "rectangle.grid.1x2",
              words: ["No connection", "Wake up"], page: .cards),
        .init(title: "Server screen", systemImage: "square.stack.3d.up",
              words: ["Sections", "Opens on", "Collapsible sites list", "Group services by category",
                      "Server section labels"], page: .serverScreen),
        .init(title: "Metrics and charts", systemImage: "chart.xyaxis.line", page: .charts),
        .init(title: "Security", systemImage: "lock.shield", page: .security),
        .init(title: "Home sites certificate", systemImage: "checkmark.seal",
              words: ["Certificate", "Profile", "Trust"], page: .homeSites),
        .init(title: "Modules", systemImage: "puzzlepiece.extension", page: .modules),
        .init(title: "Scripts", systemImage: "terminal", page: .scripts),
        .init(title: "iCloud sync", systemImage: "icloud", page: .cloudSync),
        .init(title: "Push notifications", systemImage: "bell.badge", page: .notifications),
        .init(title: "Sounds and haptics", systemImage: "speaker.wave.2",
              words: ["Haptic feedback", "Sounds"], page: .sounds),
        .init(title: "Widgets", systemImage: "square.grid.2x2",
              words: ["Background", "Refresh widgets now", "Widgets reread"], page: .widgets),
        .init(title: "Apple TV", systemImage: "appletv", page: .appleTV),
        .init(title: "DNS API", systemImage: "cloud", page: .dnsAPI),
        .init(title: "Proxies", systemImage: "arrow.triangle.swap", page: .proxies),
        .init(title: "About", systemImage: "info.circle", page: .about),
    ]

    /// Matches ignoring case and accents, in either language
    static func matches(_ query: String, _ entry: SettingsSearchEntry) -> Bool {
        let wanted = fold(query)
        guard !wanted.isEmpty else { return false }
        let texts = ([entry.title] + entry.words).flatMap { [$0, UIL10n.string($0)] }
        return texts.contains { fold($0).contains(wanted) }
    }

    private static func fold(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespaces)
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }
}

/// Pages whose name or contents mention the query
struct SettingsSearchResults: View {
    let query: String
    @ObservedObject private var modules = ModuleSettings.shared

    var body: some View {
        let found = SettingsSearch.entries.filter { offered($0) && SettingsSearch.matches(query, $0) }
        Section {
            if found.isEmpty {
                Text("Nothing matches “\(query)”").foregroundStyle(.secondary)
            }
            ForEach(found) { entry in
                PaneLink {
                    destination(entry.page)
                } label: {
                    Label(LocalizedStringKey(entry.title), systemImage: entry.systemImage)
                }
            }
        }
    }

    private func offered(_ entry: SettingsSearchEntry) -> Bool {
        switch entry.page {
        case .scripts: return modules.isOn(.scripts)
        case .widgets:
            #if os(tvOS)
            return false
            #else
            return true
            #endif
        case .appleTV, .bars:
            #if os(iOS)
            return entry.page == .appleTV || AppearanceBarsView.isOffered
            #else
            return false
            #endif
        default: return true
        }
    }

    @ViewBuilder
    private func destination(_ page: SettingsSearchPage) -> some View {
        switch page {
        case .appearance: AppearanceSettingsView()
        case .app: AppearanceAppView()
        case .sections: TabBarSettingsView()
        case .problemSummary: AppearanceProblemSummaryView()
        case .cards: AppearanceCardsView()
        case .serverScreen: AppearanceServerScreenView()
        case .charts: AppearanceChartsView()
        case .security: SecuritySettingsView()
        case .homeSites: HomeSitesCertificateView()
        case .modules: ModulesSettingsView()
        case .scripts: ScriptsView()
        case .cloudSync: CloudSyncSettingsView()
        case .notifications: NotificationSettingsView()
        case .sounds: SoundsAndHapticsView()
        case .widgets:
            #if !os(tvOS)
            WidgetSettingsView()
            #endif
        case .dnsAPI: DNSAPISettingsView().licenseLocked()
        case .proxies: ProxySettingsView().licenseLocked()
        case .about: AboutView()
        case .bars, .appleTV: platformOnly(page)
        }
    }

    @ViewBuilder
    private func platformOnly(_ page: SettingsSearchPage) -> some View {
        #if os(iOS)
        if page == .bars { AppearanceBarsView() } else { AppleTVSettingsView() }
        #endif
    }
}
