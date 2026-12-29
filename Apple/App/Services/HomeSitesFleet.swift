import Foundation
import Security
import ServerControl

/// The shared home-sites authority across every server here
@MainActor
enum HomeSitesFleet {
    /// Moves the other home-site servers onto the shared root
    static func spread(skipping current: Deployment.ID) async {
        let fleet = (try? FileDeploymentStore().load()) ?? []
        for deployment in fleet where deployment.id != current
            && deployment.usesAgent {
            _ = try? await DashboardViewModel(deployment: deployment).homeSitesRootCA()
        }
    }

    #if !STORE_EDITION
    /// Offers the root to this device; what to do next
    static func offer(_ pem: String, label: String) async throws -> String {
        if isTrusted(pem) {
            return UIL10n.string("This device already trusts the home sites of your servers.")
        }
        guard let profile = InternalCertificateProfile.mobileconfig(pem: pem, serverName: label) else {
            throw ServerControlError.notConfigured(UIL10n.string("This server has no certificate of its own yet."))
        }
        let step = try await ProfileInstaller.install(profile, fileName: "\(label)-root-ca.mobileconfig")
        return step == .openSettings
            ? UIL10n.string("Open Settings, tap Profile Downloaded, install it, then switch it on under General › About › Certificate Trust Settings.")
            : UIL10n.string("Confirm the install in the prompt, then set the certificate to Always Trust in Keychain Access.")
    }
    #endif

    /// Whether this device trusts the root for websites
    static func isTrusted(_ pem: String) -> Bool {
        guard let der = InternalCertificateProfile.der(fromPEM: pem),
              let certificate = SecCertificateCreateWithData(nil, der as CFData) else { return false }
        var trust: SecTrust?
        guard SecTrustCreateWithCertificates(certificate, SecPolicyCreateSSL(true, nil), &trust) == errSecSuccess,
              let trust else { return false }
        return SecTrustEvaluateWithError(trust, nil)
    }
}
