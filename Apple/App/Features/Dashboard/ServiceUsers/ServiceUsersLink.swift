import SwiftUI

struct ServiceUsersLink: View {
    var viewModel: DashboardViewModel
    let serviceID: String
    let name: String

    var body: some View {
        if viewModel.serviceUsersSupport[serviceID] == true {
            PaneLink {
                ServiceUsersView(viewModel: viewModel, serviceID: serviceID, name: name)
            } label: {
                Label("Users", systemImage: "person.2")
            }
        }
    }
}

#if DEBUG
/// What a screenshot run asks of the users screen
enum DemoUsersScreen {
    static var asked: String? {
        ProcessInfo.processInfo.environment["GRYONIXNEXUS_DEMO_OPEN_USERS"]
    }

    static var serviceID: String? { asked?.split(separator: ":").first.map(String.init) }

    static var mode: String? {
        guard let asked, let colon = asked.firstIndex(of: ":") else { return nil }
        return String(asked[asked.index(after: colon)...])
    }
}
#endif
