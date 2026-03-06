import Foundation

// MARK: - Top-level API response

struct BusAPIResponse: Decodable {
    let visits: [String: [BusVisit]]
    let stopInfo: StopInfo?

    enum CodingKeys: String, CodingKey {
        case visits
        case stopInfo = "stop_info"
    }
}

// MARK: - Per-visit

struct BusVisit: Decodable, Identifiable {
    let lineName: String
    let eta: String
    let tripId: String
    let staticInfo: StaticInfo?
    let stopCode: String?

    var id: String { tripId }

    enum CodingKeys: String, CodingKey {
        case lineName = "line_name"
        case eta
        case tripId = "trip_id"
        case staticInfo = "static_info"
        case stopCode = "stop_code"
    }

    // Computed ETA date using shared formatter
    var etaDate: Date? {
        BusDateFormatter.shared.date(from: eta)
    }

    // Minutes until arrival (nil if ETA is unparseable, in the past, or < 1 min away)
    var minutesUntilArrival: Int? {
        guard let date = etaDate else { return nil }
        let seconds = date.timeIntervalSinceNow
        guard seconds >= 60 else { return nil }
        return Int(seconds / 60)
    }

    var destinationName: String {
        staticInfo?.route?.destination?.name?.en ?? "Unknown"
    }
}

// MARK: - Static info

struct StaticInfo: Decodable {
    let route: RouteInfo?
}

struct RouteInfo: Decodable {
    let destination: DestinationInfo?
}

struct DestinationInfo: Decodable {
    let name: LocalizedName?
}

struct LocalizedName: Decodable {
    let en: String?

    enum CodingKeys: String, CodingKey {
        case en = "EN"
    }
}

// MARK: - Stop info

struct StopInfo: Decodable {
    let name: LocalizedName?
}

// MARK: - Pre-computed display model

/// Minutes are computed once at poll time so views never call Date() dynamically.
struct BusDisplayItem: Identifiable, Equatable {
    let id: String        // tripId
    let lineName: String
    let destination: String
    let minutes: Int
    let isNear: Bool
}

// MARK: - Date formatter

final class BusDateFormatter {
    static let shared = BusDateFormatter()

    private let formatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd HH:mm:ssZZZZZ"
        return f
    }()

    func date(from string: String) -> Date? {
        formatter.date(from: string)
    }
}
