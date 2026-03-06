import SwiftUI
import UserNotifications

struct SettingsView: View {
    @ObservedObject private var config = ConfigStore.shared

    @State private var stationCode: String = ""
    @State private var trackedLines: [String] = []
    @State private var notifyMinutes: Int = 15
    @State private var pollIntervalSeconds: Int = 60
    @State private var newLine: String = ""
    @State private var saved = false
    @State private var notificationsEnabled: Bool = true
    @State private var notificationStatus: UNAuthorizationStatus = .notDetermined

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {

                // Station
                group(header: "Station") {
                    TextField("Station number (e.g. 2011)", text: $stationCode)
                        .textFieldStyle(.roundedBorder)
                }

                // Tracked Lines
                group(header: "Tracked Lines") {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(trackedLines, id: \.self) { line in
                            HStack {
                                Text(line)
                                Spacer()
                                Button {
                                    trackedLines.removeAll { $0 == line }
                                } label: {
                                    Image(systemName: "minus.circle.fill")
                                        .foregroundColor(.red)
                                }
                                .buttonStyle(.plain)
                            }
                        }

                        HStack {
                            TextField("Line number", text: $newLine)
                                .textFieldStyle(.roundedBorder)
                                .onSubmit { addLine() }
                            Button("Add", action: addLine)
                                .disabled(newLine.trimmingCharacters(in: .whitespaces).isEmpty)
                        }
                    }
                }

                // Timing
                group(header: "Timing") {
                    VStack(alignment: .leading, spacing: 8) {
                        Stepper("Notify when ≤ \(notifyMinutes) min away",
                                value: $notifyMinutes, in: 1...60)
                        Stepper("Poll every \(pollIntervalSeconds) sec",
                                value: $pollIntervalSeconds, in: 30...300, step: 10)
                    }
                }

                // Notifications
                group(header: "Notifications") {
                    VStack(alignment: .leading, spacing: 8) {
                        Toggle("Enable notifications", isOn: $notificationsEnabled)

                        Divider()

                        HStack {
                            Image(systemName: notificationStatusIcon)
                                .foregroundColor(notificationStatusColor)
                            Text("macOS permission: \(notificationStatusShort)")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            Spacer()
                            if notificationStatus == .denied {
                                Button("Open Settings") {
                                    NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.notifications")!)
                                }
                                .font(.caption)
                            }
                        }

                        Button("Send Test Notification") {
                            Task { await sendTestNotification() }
                        }
                        .disabled(notificationStatus != .authorized)
                    }
                }

                // Save
                HStack {
                    Spacer()
                    if saved {
                        Label("Saved", systemImage: "checkmark.circle.fill")
                            .foregroundColor(.green)
                            .transition(.opacity)
                    }
                    Button("Save", action: saveSettings)
                        .keyboardShortcut(.return)
                        .buttonStyle(.borderedProminent)
                }
            }
            .padding(20)
        }
        .frame(width: 360, height: 500)
        .onAppear {
            loadSettings()
            Task { await checkNotificationStatus() }
        }
    }

    // MARK: - Notification status

    private var notificationStatusIcon: String {
        switch notificationStatus {
        case .authorized: return "bell.fill"
        case .denied:     return "bell.slash.fill"
        default:          return "bell.badge"
        }
    }

    private var notificationStatusColor: Color {
        switch notificationStatus {
        case .authorized: return .green
        case .denied:     return .red
        default:          return .orange
        }
    }

    private var notificationStatusShort: String {
        switch notificationStatus {
        case .authorized:    return "Granted"
        case .denied:        return "Denied"
        case .notDetermined: return "Not requested"
        default:             return "Unknown"
        }
    }

    private func checkNotificationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        notificationStatus = settings.authorizationStatus
    }

    private func sendTestNotification() async {
        let content = UNMutableNotificationContent()
        content.title = "NextBus Test"
        content.body = "Notifications are working!"
        content.sound = .default
        let request = UNNotificationRequest(identifier: "test-\(Date().timeIntervalSince1970)",
                                            content: content, trigger: nil)
        do {
            try await UNUserNotificationCenter.current().add(request)
        } catch {
            print("Test notification error: \(error)")
        }
    }

    // MARK: - Section helper

    @ViewBuilder
    private func group<Content: View>(header: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(header)
                .font(.headline)
            content()
                .padding(10)
                .background(Color(NSColor.controlBackgroundColor))
                .cornerRadius(8)
        }
    }

    // MARK: - Helpers

    private func loadSettings() {
        stationCode = config.stationCode
        trackedLines = config.trackedLines
        notifyMinutes = config.notifyMinutes
        pollIntervalSeconds = config.pollIntervalSeconds
        notificationsEnabled = config.notificationsEnabled
    }

    private func addLine() {
        let trimmed = newLine.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty, !trackedLines.contains(trimmed) else { return }
        trackedLines.append(trimmed)
        newLine = ""
    }

    private func saveSettings() {
        config.stationCode = stationCode
        config.trackedLines = trackedLines
        config.notifyMinutes = notifyMinutes
        config.pollIntervalSeconds = pollIntervalSeconds
        config.notificationsEnabled = notificationsEnabled
        Task { await MonitorService.shared.poll() }
        withAnimation { saved = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation { saved = false }
        }
    }
}
