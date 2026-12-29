import Foundation
import ServerControl
import UserNotifications

#if !os(tvOS)
/// Notifications copied into the events list
extension FleetEventLog {
    func record(_ notification: UNNotification) {
        let content = notification.request.content
        let gnx = content.userInfo["gnx"] as? [String: Any]
        let serverID = gnx.flatMap { AlertDestination(gnx: $0)?.deploymentID }
        recordNotification(id: notification.request.identifier, title: content.title, body: content.body,
                           serverID: serverID, server: Self.serverName(serverID), date: notification.date)
    }

    /// Adds notifications already in Notification Center
    func importDelivered() async {
        let delivered = await UNUserNotificationCenter.current().deliveredNotifications()
        delivered.sorted { $0.date < $1.date }.forEach(record)
    }

    private static func serverName(_ id: UUID?) -> String {
        guard let id else { return "" }
        return ((try? FileDeploymentStore().load()) ?? []).first { $0.id == id }?.name ?? ""
    }
}
#endif
