import Foundation
import UserNotifications
import Combine

@MainActor
final class MonitorService: ObservableObject {
    static let shared = MonitorService()

    // MARK: - Published state

    /// Pre-computed display items — minutes baked in at poll time, never stale.
    @Published var displayItems: [BusDisplayItem] = []
    @Published var lastUpdated: Date?
    @Published var errorMessage: String?

    // MARK: - Private

    private var allVisitsCache: [BusVisit] = []   // kept for notification logic
    private var notifiedTripIds: Set<String> = []
    private var isPolling = false
    private var timer: Timer?
    private var cancellables = Set<AnyCancellable>()

    private let config = ConfigStore.shared

    // MARK: - Init

    private init() {}

    // MARK: - Lifecycle

    func start() {
        scheduleTimer()

        config.$pollIntervalSeconds
            .dropFirst()
            .sink { [weak self] _ in self?.scheduleTimer() }
            .store(in: &cancellables)

        Task { await poll() }
    }

    private func scheduleTimer() {
        timer?.invalidate()
        let interval = TimeInterval(config.pollIntervalSeconds)
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            Task { await self?.poll() }
        }
    }

    // MARK: - Poll

    func poll() async {
        guard !isPolling else { return }
        guard !config.stationCode.isEmpty else { return }

        isPolling = true
        defer { isPolling = false }

        do {
            let allVisits = try await APIService.shared.fetchBuses(stationCode: config.stationCode)
            handleVisits(allVisits)
            await sendPendingNotifications()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    // MARK: - Process visits (sync — no suspension points, no races)

    private func handleVisits(_ allVisits: [BusVisit]) {
        let tracked = Set(config.trackedLines)
        let threshold = config.notifyMinutes
        let now = Date()

        let filtered = allVisits
            .filter { tracked.contains($0.lineName) }
            .compactMap { visit -> (BusVisit, Int)? in
                guard let date = visit.etaDate else { return nil }
                let seconds = date.timeIntervalSince(now)
                guard seconds >= 60 else { return nil }
                return (visit, Int(seconds / 60))
            }
            .sorted { $0.1 < $1.1 }

        // Bake minutes into display items at poll time
        displayItems = filtered.map { visit, minutes in
            BusDisplayItem(
                id: visit.tripId,
                lineName: visit.lineName,
                destination: visit.destinationName,
                minutes: minutes,
                isNear: minutes <= threshold
            )
        }

        allVisitsCache = allVisits
        lastUpdated = now

        // Cleanup stale trip IDs
        let currentTripIds = Set(allVisits.map(\.tripId))
        notifiedTripIds = notifiedTripIds.intersection(currentTripIds)
    }

    // MARK: - Notifications (async, runs after handleVisits)

    private func sendPendingNotifications() async {
        let threshold = config.notifyMinutes
        for item in displayItems {
            guard config.notificationsEnabled,
                  item.minutes <= threshold,
                  !notifiedTripIds.contains(item.id) else { continue }

            let sent = await sendNotification(lineName: item.lineName,
                                              destination: item.destination,
                                              minutes: item.minutes,
                                              tripId: item.id)
            if sent { notifiedTripIds.insert(item.id) }
        }
    }

    private func sendNotification(lineName: String, destination: String,
                                   minutes: Int, tripId: String) async -> Bool {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        guard settings.authorizationStatus == .authorized else { return false }

        let content = UNMutableNotificationContent()
        content.title = "Line \(lineName) in \(minutes) min"
        content.body = "Heading to \(destination)"
        content.sound = .default

        let request = UNNotificationRequest(identifier: tripId, content: content, trigger: nil)
        do {
            try await UNUserNotificationCenter.current().add(request)
            return true
        } catch {
            print("Notification error: \(error)")
            return false
        }
    }
}
