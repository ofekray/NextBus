import SwiftUI

@main
struct NextBusApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // No scenes needed — UI is driven entirely by the menu bar status item
        // and manually created NSWindows in AppDelegate.
        Settings { EmptyView() }
    }
}
