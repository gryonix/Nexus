public struct StalwartService: MailEngineService {
    public static let composeProject = "stalwart"
    public static let serviceName = "stalwart"
    /// An exact tag, never the floating v1
    public static let image = "stalwartlabs/stalwart:v1.2.4"
    /// Loopback port Caddy proxies to
    public static let webUIPort = 8105
    public static let wrapperTarget = ServiceID.stalwart.rawValue

    /// Sync script + timer that hand Caddy's certificate to Stalwart
    public static let certSyncScriptPath = "/opt/gryonixnexus-stalwart-cert-sync.sh"
    public static let certSyncUnit = "gryonixnexus-stalwart-cert-sync"
    /// Root-owned DKIM dump for the app's configuration export
    public static let dkimDumpScriptPath = "/opt/gryonixnexus-stalwart-dkim.sh"
    public static let dkimMarker = "GRYONIXNEXUS_DKIM"
    /// The administrator's saved login
    public static let adminFile = ".admin"

    public let id = ServiceID.stalwart
    public let displayName = "Stalwart"
    public let adminPath: String? = "/admin"
    public let systemImage = "tray.full"
    /// One mail stack at a time
    public let category = ServiceCategory.mail
    public let runtime = ServiceRuntime.docker(composeProject: Self.composeProject)
    public let resources = ServiceResources(memoryMB: 512, diskGB: 4)

    public init() {}

    public func requiredHostname(forDomain domain: String) -> String? {
        "mail.\(domain)"
    }

    /// The agent writes the compose file
    public func composeFile(_ context: ServiceContext) -> ComposeFile? { nil }

    /// What the agent writes once the setup wizard is done
    public static func composeContents(_ context: ServiceContext) -> String {
        let path = context.settings.stalwartPath
        let ports = StalwartService().firewallPorts(context).map { "      - \"\($0.port):\($0.port)\"" }
            .joined(separator: "\n")
        return """
        services:
          \(serviceName):
            image: \(image)
            init: true
            restart: unless-stopped
            hostname: mail.\(context.domain)
            ports:
        \(ports)
              - "127.0.0.1:\(webUIPort):8080"
            volumes:
              - \(path)/etc:/etc/stalwart
              - \(path)/data:/var/lib/stalwart

        """
    }

    /// The agent does the install
    public func setupSteps(_ context: ServiceContext) -> [String] {
        ["log \"Stalwart (\(Self.image)): \(L10nServices.stalwartAgentInstalls(context.language))\""]
    }

    public func firewallPorts(_ context: ServiceContext) -> [FirewallPort] {
        [
            FirewallPort(25, comment: "SMTP"),
            FirewallPort(465, comment: "SMTPS (implicit TLS)"),
            FirewallPort(587, comment: "Submission (STARTTLS)"),
            FirewallPort(993, comment: "IMAPS (implicit TLS)"),
            FirewallPort(4190, comment: "Sieve")
        ]
    }

    public func webIngress(_ context: ServiceContext) -> WebIngress? {
        WebIngress(hostname: "mail.\(context.domain)", upstreamPort: Self.webUIPort, publicPaths: Self.syncPaths)
    }

    /// Paths apps call, open outside the VPN
    public static let syncPaths = [
        "/jmap", "/jmap/*", "/.well-known/jmap", "/dav", "/dav/*", "/.well-known/caldav", "/.well-known/carddav",
        "/login", "/device", "/auth/*", "/api/auth", "/api/auth/client",
        "/.well-known/oauth-authorization-server", "/.well-known/openid-configuration",
        "/.well-known/oauth-protected-resource", "/.well-known/user-agent-configuration.json",
    ]

    public func dnsHostnames(_ context: ServiceContext) -> [String] { [] }

    public func extraSudoers(_ context: ServiceContext) -> [PrivilegedCommand] {
        [PrivilegedCommand(binaryPath: Self.dkimDumpScriptPath, arguments: "")]
    }

    public func reportSteps(_ context: ServiceContext) -> [String] {
        let path = context.settings.stalwartPath
        let lang = context.language
        let hostname = "mail.\(context.domain)"
        return [
            #"""
            echo "Stalwart:     https://\#(hostname)/admin"
            echo "  \#(L10nServices.administratorLabel(lang)): $(sed -n 1p \#(path)/\#(Self.adminFile) 2>/dev/null)"
            echo "  \#(L10nServices.passwordGeneratedOnServerLabel(lang)): $(sed -n 2p \#(path)/\#(Self.adminFile) 2>/dev/null)"
            echo "  \#(L10nServices.dkimRecordsLabel(lang)):"
            \#(Self.dkimDumpScriptPath) 2>/dev/null | grep '^\#(Self.dkimMarker) ' | while read -r _ NAME VALUE; do
              echo "    $NAME TXT $VALUE"
            done || echo "    \#(L10nServices.stalwartDKIMPendingNote(lang))"
            """#
        ]
    }

    public func actions(_ context: ServiceContext) -> ServiceActions {
        let path = context.settings.stalwartPath
        return ServiceActions(
            statusProbe: .composeProject(
                project: Self.composeProject,
                list: PrivilegedCommand(binaryPath: "/usr/bin/docker",
                                        arguments: "compose -p \(Self.composeProject) ps")
            ),
            restart: ServicePower.compose(project: Self.composeProject, "restart", timeoutClass: .long),
            start: ServicePower.compose(project: Self.composeProject, "start", timeoutClass: .long),
            stop: ServicePower.compose(project: Self.composeProject, "stop", timeoutClass: .long),
            backup: .wrapperScript(BackupWrapperSpec(
                wrapperTarget: Self.wrapperTarget,
                backupDir: context.backupDirectory(for: id),
                run: ServiceCommand(
                    PrivilegedCommand(binaryPath: BackupWrapperSpec.wrapperPath, arguments: ""),
                    timeoutClass: .long,
                    streamsOutput: true
                ),
                plan: .archive(ArchiveBackupPlan(
                    composeProject: Self.composeProject,
                    dataPath: path,
                    dataPart: .files,
                    databases: [],
                    quiesceServices: [Self.serviceName],
                    encryptsByDefault: true,
                    sizePaths: ["\(path)/data"],
                    excludes: []
                ))
            )),
            restore: RestoreSpec(
                wrapperTarget: Self.wrapperTarget,
                backupDir: context.backupDirectory(for: id),
                needsPassphrase: false,
                privileged: PrivilegedCommand(binaryPath: RestoreSpec.wrapperPath, arguments: "")
            )
        )
    }

    public func updateSpec(_ context: ServiceContext) -> UpdateSpec {
        UpdateSpec(images: [Self.image])
    }

    public func uninstallSpec(_ context: ServiceContext) -> UninstallSpec {
        UninstallSpec(
            composeProject: Self.composeProject,
            dataPaths: [context.settings.stalwartPath],
            postSteps: [
                "systemctl disable --now \(Self.certSyncUnit).timer >/dev/null 2>&1 || true",
                "rm -f /etc/systemd/system/\(Self.certSyncUnit).service "
                    + "/etc/systemd/system/\(Self.certSyncUnit).timer "
                    + "'\(Self.certSyncScriptPath)' '\(Self.dkimDumpScriptPath)'",
                "rm -f '\(Self.certSyncScriptPath)'.bak.* '\(Self.dkimDumpScriptPath)'.bak.*",
                "systemctl daemon-reload || true"
            ]
        )
    }
}
