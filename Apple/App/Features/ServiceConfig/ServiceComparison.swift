import ServiceCatalog

/// What sets a service apart within its section
struct ServiceComparison {
    let id: ServiceID
    /// Short: which apps people use it with
    let apps: String
    /// One sentence: when to pick it
    let bestFor: String

    /// Every service a section offers, in catalog order
    static func entries(in category: ServiceCategory, scope: DeploymentScope,
                        selected: Set<ServiceID>) -> [ServiceComparison] {
        ServiceRegistry.services(in: category, scope: scope, selected: selected)
            .compactMap { byID[$0.id] }
    }

    private static var dlna: ServiceComparison {
        #if STORE_EDITION
        .init(id: .upmpdcli, apps: "DLNA apps", bestFor: "Lets DLNA apps play here.")
        #else
        .init(id: .upmpdcli, apps: "Android, DLNA apps", bestFor: "Lets Android and DLNA apps play here.")
        #endif
    }

    static func entry(for id: ServiceID) -> ServiceComparison? { byID[id] }

    private static let byID: [ServiceID: ServiceComparison] = Dictionary(
        uniqueKeysWithValues: (mail + people + network + homeAndAI + audio).map { ($0.id, $0) })

    private static let mail: [ServiceComparison] = [
        .init(id: .mailcow, apps: "Any mail app, webmail",
              bestFor: "The most complete: webmail, calendars, contacts and an admin panel."),
        .init(id: .mailu, apps: "Any mail app, webmail",
              bestFor: "A full mail server with webmail and an admin panel, on less memory."),
        .init(id: .dockerMailserver, apps: "Any mail app",
              bestFor: "The lightest: mail only, no webmail — mailboxes are managed from this app."),
        .init(id: .stalwart, apps: "Any mail app",
              bestFor: "A modern single-binary mail server with an admin panel, on very little memory.")
    ]

    private static let people: [ServiceComparison] = [
        .init(id: .vaultwarden, apps: "Bitwarden apps",
              bestFor: "The lightest; works with the official Bitwarden apps and extensions everywhere."),
        .init(id: .psono, apps: "Own apps, extensions",
              bestFor: "Made for teams: sharing, groups and an audit log."),
        .init(id: .passbolt, apps: "Own apps, extensions",
              bestFor: "Team password sharing built on personal encryption keys."),
        .init(id: .nextcloud, apps: "Desktop and phone",
              bestFor: "Files plus calendar, contacts, office documents and hundreds of add-ons."),
        .init(id: .seafile, apps: "Desktop and phone",
              bestFor: "Fast, dependable file sync — files only, nothing else."),
        .init(id: .immich, apps: "Phone apps",
              bestFor: "Like Google Photos: automatic phone backup, faces and smart search."),
        .init(id: .photoprism, apps: "Browser",
              bestFor: "Organises an existing photo archive: tags, places, search. No phone backup app."),
        .init(id: .jellyfin, apps: "TV, phone, browser",
              bestFor: "Your own Netflix for the films, series and music you already have."),
        .init(id: .forgejo, apps: "Browser, any Git app",
              bestFor: "Light GitHub-style hosting: repositories, issues, pull requests, CI."),
        .init(id: .gitlab, apps: "Browser, any Git app",
              bestFor: "Everything built in — CI/CD, registry, planning — but it needs 8 GB of memory.")
    ]

    private static let network: [ServiceComparison] = [
        .init(id: .adguardHome, apps: "Any device",
              bestFor: "Filters everywhere, also away from home, through encrypted DNS."),
        .init(id: .pihole, apps: "Devices at home",
              bestFor: "The classic home filter: plain DNS that your router hands out."),
        .init(id: .headscale, apps: "Tailscale apps",
              bestFor: "Your own control server for Tailscale apps — no Tailscale account needed."),
        .init(id: .tailscaleNode, apps: "Tailscale apps",
              bestFor: "Adds this server to your existing Tailscale account; nothing to host."),
        .init(id: .cloudflared, apps: "Any browser",
              bestFor: "Publishes the sites without opening ports, even with no public IP."),
        .init(id: .authelia, apps: "Any browser",
              bestFor: "One shared login in front of the admin pages that have none of their own."),
        .init(id: .homepage, apps: "Any browser",
              bestFor: "A start page with a link to every service on this server.")
    ]

    private static let homeAndAI: [ServiceComparison] = [
        .init(id: .minecraftJava, apps: "Minecraft on PC and Mac",
              bestFor: "Computer players, with mods and plugins."),
        .init(id: .minecraftBedrock, apps: "Phones, consoles, Windows",
              bestFor: "Players on phones, tablets and consoles."),
        .init(id: .openWebUI, apps: "Browser",
              bestFor: "A ChatGPT-style chat for your own models or a provider's."),
        .init(id: .ollama, apps: "None — an engine",
              bestFor: "Runs the models on this machine; other services talk to it."),
        .init(id: .anythingLLM, apps: "Browser, desktop",
              bestFor: "Chat with your own documents: upload files, ask questions about them."),
        .init(id: .liteLLM, apps: "None — an API",
              bestFor: "One API key in front of many model providers, with spending limits."),
        .init(id: .qdrant, apps: "None — a database",
              bestFor: "Stores document search data for the chat services."),
        .init(id: .searxng, apps: "Browser",
              bestFor: "Private web search, and live web results for the chat."),
        .init(id: .openclaw, apps: "Your messengers",
              bestFor: "An assistant that answers you in Telegram, WhatsApp and other messengers."),
        .init(id: .n8n, apps: "Browser",
              bestFor: "Links your services: when something happens, run the next steps."),
        .init(id: .homeAssistant, apps: "Phone apps, browser",
              bestFor: "The hub for the whole house: lights, sensors, heating, cameras."),
        .init(id: .mosquitto, apps: "None — for devices",
              bestFor: "The message channel many smart devices talk over (MQTT)."),
        .init(id: .zigbee2MQTT, apps: "None — for devices",
              bestFor: "Zigbee lamps and sensors through a USB stick, without vendor hubs.")
    ]

    private static let audio: [ServiceComparison] = [
        .init(id: .shairportSync, apps: "iPhone, iPad, Mac",
              bestFor: "Makes this machine an AirPlay speaker."),
        .init(id: .uxplay, apps: "iPhone, iPad, Mac",
              bestFor: "Shows your Apple screen on the TV this machine is plugged into."),
        .init(id: .odio, apps: "Any phone, browser",
              bestFor: "Everything for music in one: Spotify, DLNA, Bluetooth, multi-room, web player."),
        .init(id: .snapserver, apps: "Snapcast speakers",
              bestFor: "Plays the same music in sync in every room."),
        .init(id: .snapclient, apps: "—",
              bestFor: "A room speaker for the multi-room server."),
        dlna,
        .init(id: .bluealsa, apps: "Any phone",
              bestFor: "A Bluetooth speaker, no PIN needed."),
        .init(id: .raspotify, apps: "Spotify app",
              bestFor: "Spotify Connect; needs Spotify Premium."),
        .init(id: .mympd, apps: "Browser",
              bestFor: "Plays a music library from this machine or a USB drive.")
    ]
}
