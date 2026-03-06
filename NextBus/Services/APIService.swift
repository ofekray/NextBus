import Foundation

final class APIService {
    static let shared = APIService()
    private init() {}

    private let baseURL = "https://curlbus.app"

    func fetchBuses(stationCode: String) async throws -> [BusVisit] {
        guard let url = URL(string: "\(baseURL)/\(stationCode)") else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: url)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.timeoutInterval = 15

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200..<300).contains(httpResponse.statusCode) else {
            throw URLError(.badServerResponse)
        }

        let decoded = try JSONDecoder().decode(BusAPIResponse.self, from: data)

        // Flatten all visits from all station keys
        let allVisits = decoded.visits.values.flatMap { $0 }
        return allVisits
    }
}
