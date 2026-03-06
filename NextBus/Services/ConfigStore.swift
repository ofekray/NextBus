import Foundation
import Combine

final class ConfigStore: ObservableObject {
    static let shared = ConfigStore()

    private let defaults = UserDefaults.standard

    // MARK: - Published config

    @Published var stationCode: String {
        didSet { defaults.set(stationCode, forKey: Keys.stationCode) }
    }

    @Published var trackedLines: [String] {
        didSet { defaults.set(trackedLines, forKey: Keys.trackedLines) }
    }

    @Published var notifyMinutes: Int {
        didSet { defaults.set(notifyMinutes, forKey: Keys.notifyMinutes) }
    }

    @Published var pollIntervalSeconds: Int {
        didSet { defaults.set(pollIntervalSeconds, forKey: Keys.pollIntervalSeconds) }
    }

    @Published var notificationsEnabled: Bool {
        didSet { defaults.set(notificationsEnabled, forKey: Keys.notificationsEnabled) }
    }

    // MARK: - Keys

    private enum Keys {
        static let stationCode = "stationCode"
        static let trackedLines = "trackedLines"
        static let notifyMinutes = "notifyMinutes"
        static let pollIntervalSeconds = "pollIntervalSeconds"
        static let notificationsEnabled = "notificationsEnabled"
    }

    // MARK: - Init

    private init() {
        stationCode = defaults.string(forKey: Keys.stationCode) ?? "2011"
        trackedLines = defaults.stringArray(forKey: Keys.trackedLines) ?? ["606", "608", "616"]
        notifyMinutes = defaults.object(forKey: Keys.notifyMinutes) as? Int ?? 15
        pollIntervalSeconds = defaults.object(forKey: Keys.pollIntervalSeconds) as? Int ?? 60
        notificationsEnabled = defaults.object(forKey: Keys.notificationsEnabled) as? Bool ?? true
    }
}
