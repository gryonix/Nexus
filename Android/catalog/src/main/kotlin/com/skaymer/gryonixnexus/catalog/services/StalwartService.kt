package com.skaymer.gryonixnexus.catalog.services

import com.skaymer.gryonixnexus.catalog.ArchiveBackupPlan
import com.skaymer.gryonixnexus.catalog.BackupPart
import com.skaymer.gryonixnexus.catalog.BackupPlan
import com.skaymer.gryonixnexus.catalog.BackupSpec
import com.skaymer.gryonixnexus.catalog.BackupWrapperSpec
import com.skaymer.gryonixnexus.catalog.ComposeFile
import com.skaymer.gryonixnexus.catalog.FirewallPort
import com.skaymer.gryonixnexus.catalog.L10nServices
import com.skaymer.gryonixnexus.catalog.MailEngineService
import com.skaymer.gryonixnexus.catalog.PrivilegedCommand
import com.skaymer.gryonixnexus.catalog.RestoreSpec
import com.skaymer.gryonixnexus.catalog.SH
import com.skaymer.gryonixnexus.catalog.ServiceActions
import com.skaymer.gryonixnexus.catalog.ServiceCategory
import com.skaymer.gryonixnexus.catalog.ServiceCommand
import com.skaymer.gryonixnexus.catalog.ServiceContext
import com.skaymer.gryonixnexus.catalog.ServiceID
import com.skaymer.gryonixnexus.catalog.ServicePower
import com.skaymer.gryonixnexus.catalog.ServiceResources
import com.skaymer.gryonixnexus.catalog.ServiceRuntime
import com.skaymer.gryonixnexus.catalog.StatusProbe
import com.skaymer.gryonixnexus.catalog.UninstallSpec
import com.skaymer.gryonixnexus.catalog.UpdateSpec
import com.skaymer.gryonixnexus.catalog.WebIngress

/** Stalwart — a mail engine the agent installs */
class StalwartService : MailEngineService {
    override val id = ServiceID.STALWART
    override val displayName = "Stalwart"
    override val adminPath: String? = "/admin"
    override val systemImage = "tray.full"

    /** One mail stack at a time */
    override val category = ServiceCategory.MAIL
    override val runtime = ServiceRuntime.Docker(COMPOSE_PROJECT)
    override val resources = ServiceResources(memoryMB = 512, diskGB = 4)

    override fun requiredHostname(domain: String): String = "mail.$domain"

    /** The agent writes the compose file */
    override fun composeFile(context: ServiceContext): ComposeFile? = null

    /** The agent does the install */
    override fun setupSteps(context: ServiceContext): List<String> =
        listOf("log \"Stalwart ($IMAGE): ${L10nServices.stalwartAgentInstalls(context.language)}\"")

    override fun firewallPorts(context: ServiceContext) = listOf(
        FirewallPort(25, comment = "SMTP"),
        FirewallPort(465, comment = "SMTPS (implicit TLS)"),
        FirewallPort(587, comment = "Submission (STARTTLS)"),
        FirewallPort(993, comment = "IMAPS (implicit TLS)"),
        FirewallPort(4190, comment = "Sieve")
    )

    override fun webIngress(context: ServiceContext) =
        WebIngress(hostname = "mail.${context.domain}", upstreamPort = WEB_UI_PORT, publicPaths = SYNC_PATHS)

    override fun dnsHostnames(context: ServiceContext): List<String> = emptyList()

    override fun extraSudoers(context: ServiceContext) =
        listOf(PrivilegedCommand(DKIM_DUMP_SCRIPT_PATH, ""))

    override fun reportSteps(context: ServiceContext): List<String> {
        val path = context.settings.stalwartPath
        val lang = context.language
        val hostname = "mail.${context.domain}"
        return listOf("""
            echo "Stalwart:     https://$hostname/admin"
            echo "  ${L10nServices.administratorLabel(lang)}: ${SH}(sed -n 1p $path/$ADMIN_FILE 2>/dev/null)"
            echo "  ${L10nServices.passwordGeneratedOnServerLabel(lang)}: ${SH}(sed -n 2p $path/$ADMIN_FILE 2>/dev/null)"
            echo "  ${L10nServices.dkimRecordsLabel(lang)}:"
            $DKIM_DUMP_SCRIPT_PATH 2>/dev/null | grep '^$DKIM_MARKER ' | while read -r _ NAME VALUE; do
              echo "    ${SH}NAME TXT ${SH}VALUE"
            done || echo "    ${L10nServices.stalwartDKIMPendingNote(lang)}"
        """.trimIndent())
    }

    override fun actions(context: ServiceContext): ServiceActions {
        val path = context.settings.stalwartPath
        return ServiceActions(
            statusProbe = StatusProbe.ComposeProject(
                project = COMPOSE_PROJECT,
                list = PrivilegedCommand("/usr/bin/docker", "compose -p $COMPOSE_PROJECT ps")
            ),
            restart = ServicePower.compose(COMPOSE_PROJECT, "restart",
                                           ServiceCommand.TimeoutClass.LONG),
            start = ServicePower.compose(COMPOSE_PROJECT, "start",
                                         ServiceCommand.TimeoutClass.LONG),
            stop = ServicePower.compose(COMPOSE_PROJECT, "stop",
                                        ServiceCommand.TimeoutClass.LONG),
            backup = BackupSpec.WrapperScript(BackupWrapperSpec(
                wrapperTarget = WRAPPER_TARGET,
                backupDir = context.backupDirectory(id),
                run = ServiceCommand(
                    PrivilegedCommand(BackupWrapperSpec.WRAPPER_PATH, ""),
                    ServiceCommand.TimeoutClass.LONG,
                    streamsOutput = true
                ),
                plan = BackupPlan.Archive(ArchiveBackupPlan(
                    composeProject = COMPOSE_PROJECT,
                    dataPath = path,
                    dataPart = BackupPart.FILES,
                    databases = emptyList(),
                    quiesceServices = listOf(SERVICE_NAME),
                    encryptsByDefault = true,
                    sizePaths = listOf("$path/data"),
                    excludes = emptyList()
                ))
            )),
            restore = RestoreSpec(
                wrapperTarget = WRAPPER_TARGET,
                backupDir = context.backupDirectory(id),
                needsPassphrase = false,
                privileged = PrivilegedCommand(RestoreSpec.WRAPPER_PATH, "")
            )
        )
    }

    override fun updateSpec(context: ServiceContext) = UpdateSpec(images = listOf(IMAGE))

    override fun uninstallSpec(context: ServiceContext) = UninstallSpec(
        composeProject = COMPOSE_PROJECT,
        dataPaths = listOf(context.settings.stalwartPath),
        postSteps = listOf(
            "systemctl disable --now $CERT_SYNC_UNIT.timer >/dev/null 2>&1 || true",
            "rm -f /etc/systemd/system/$CERT_SYNC_UNIT.service " +
                "/etc/systemd/system/$CERT_SYNC_UNIT.timer " +
                "'$CERT_SYNC_SCRIPT_PATH' '$DKIM_DUMP_SCRIPT_PATH'",
            "rm -f '$CERT_SYNC_SCRIPT_PATH'.bak.* '$DKIM_DUMP_SCRIPT_PATH'.bak.*",
            "systemctl daemon-reload || true"
        )
    )

    companion object {
        const val COMPOSE_PROJECT = "stalwart"
        const val SERVICE_NAME = "stalwart"

        /** An exact tag, never the floating v1 */
        const val IMAGE = "stalwartlabs/stalwart:v1.2.4"

        /** Loopback port Caddy proxies to */
        const val WEB_UI_PORT = 8105

        /** Paths apps call, open outside the VPN */
        val SYNC_PATHS = listOf(
            "/jmap", "/jmap/*", "/.well-known/jmap", "/dav", "/dav/*", "/.well-known/caldav", "/.well-known/carddav",
            "/login", "/device", "/auth/*", "/api/auth", "/api/auth/client",
            "/.well-known/oauth-authorization-server", "/.well-known/openid-configuration",
            "/.well-known/oauth-protected-resource", "/.well-known/user-agent-configuration.json",
        )
        val WRAPPER_TARGET = ServiceID.STALWART.rawValue

        const val CERT_SYNC_SCRIPT_PATH = "/opt/gryonixnexus-stalwart-cert-sync.sh"
        const val CERT_SYNC_UNIT = "gryonixnexus-stalwart-cert-sync"
        const val DKIM_DUMP_SCRIPT_PATH = "/opt/gryonixnexus-stalwart-dkim.sh"
        const val DKIM_MARKER = "GRYONIXNEXUS_DKIM"

        /** The administrator's saved login */
        const val ADMIN_FILE = ".admin"

        /** What the agent writes once the setup wizard is done */
        fun composeContents(context: ServiceContext): String {
            val path = context.settings.stalwartPath
            val lines = mutableListOf(
                "services:",
                "  $SERVICE_NAME:",
                "    image: $IMAGE",
                "    init: true",
                "    restart: unless-stopped",
                "    hostname: mail.${context.domain}",
                "    ports:"
            )
            for (port in StalwartService().firewallPorts(context)) {
                lines += "      - \"${port.port}:${port.port}\""
            }
            lines += "      - \"127.0.0.1:$WEB_UI_PORT:8080\""
            lines += "    volumes:"
            lines += "      - $path/etc:/etc/stalwart"
            lines += "      - $path/data:/var/lib/stalwart"
            return lines.joinToString("\n") + "\n"
        }
    }
}
