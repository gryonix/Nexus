package com.skaymer.gryonixnexus.transport

import java.io.File
import java.net.InetSocketAddress
import java.net.ServerSocket
import java.net.Socket
import java.nio.file.Files

/** A throwaway sshd on loopback, limited to given exchanges */
class LocalOpenSshd(private val kexAlgorithms: String, private val rekeyLimit: String = "default none") : AutoCloseable {
    private val directory: File = Files.createTempDirectory("pq-sshd").toFile()
    private var process: Process? = null

    val port: Int = ServerSocket(0).use { it.localPort }
    val clientKey: File = File(directory, "client")

    fun start(): LocalOpenSshd {
        keygen("host")
        keygen("client")
        File(directory, "authorized_keys").writeText(File(directory, "client.pub").readText())
        File(directory, "sshd_config").writeText(config())
        process = ProcessBuilder(SSHD, "-D", "-e", "-f", File(directory, "sshd_config").path)
            .redirectErrorStream(true)
            .redirectOutput(File(directory, "sshd.log"))
            .start()
        waitUntilListening()
        return this
    }

    val log: String get() = File(directory, "sshd.log").takeIf { it.exists() }?.readText().orEmpty()

    private fun config() = """
        Port $port
        ListenAddress 127.0.0.1
        HostKey ${File(directory, "host").path}
        PidFile none
        AuthorizedKeysFile ${File(directory, "authorized_keys").path}
        PubkeyAuthentication yes
        PasswordAuthentication no
        KbdInteractiveAuthentication no
        UsePAM no
        StrictModes no
        KexAlgorithms $kexAlgorithms
        RekeyLimit $rekeyLimit
        LogLevel DEBUG1
    """.trimIndent()

    private fun keygen(name: String) {
        val done = ProcessBuilder(KEYGEN, "-q", "-t", "ed25519", "-N", "", "-f", File(directory, name).path)
            .redirectErrorStream(true)
            .start()
        check(done.waitFor() == 0) { "ssh-keygen failed" }
    }

    private fun waitUntilListening() {
        repeat(100) {
            check(process?.isAlive == true) { "sshd exited: $log" }
            if (runCatching { Socket().use { it.connect(InetSocketAddress("127.0.0.1", port), 200) } }.isSuccess) return
            Thread.sleep(100)
        }
        error("sshd never listened: $log")
    }

    override fun close() {
        process?.destroyForcibly()
        directory.deleteRecursively()
    }

    companion object {
        const val SSHD = "/usr/sbin/sshd"
        const val KEYGEN = "/usr/bin/ssh-keygen"

        /** Whether the system OpenSSH can run this key exchange */
        fun supports(algorithm: String): Boolean {
            if (!File(SSHD).canExecute() || !File(KEYGEN).canExecute()) return false
            val query = runCatching {
                ProcessBuilder("/usr/bin/ssh", "-Q", "kex").redirectErrorStream(true).start()
            }.getOrNull() ?: return false
            return query.inputStream.bufferedReader().readLines().contains(algorithm)
        }
    }
}
