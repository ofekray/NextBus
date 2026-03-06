import SwiftUI

struct ArrivalsView: View {
    @ObservedObject private var monitor = MonitorService.shared
    @ObservedObject private var config = ConfigStore.shared

    private let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f
    }()

    var body: some View {
        VStack(spacing: 0) {
            // Header bar
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Next Bus Arrivals")
                        .font(.headline)
                    if !config.stationCode.isEmpty {
                        Text("Station \(config.stationCode)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    if let updated = monitor.lastUpdated {
                        Text("Updated: \(timeFormatter.string(from: updated))")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Button {
                        Task { await monitor.poll() }
                    } label: {
                        Label("Refresh", systemImage: "arrow.clockwise")
                            .font(.caption)
                    }
                    .buttonStyle(.plain)
                    .foregroundColor(.accentColor)
                }
            }
            .padding()

            Divider()

            if let error = monitor.errorMessage {
                VStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.largeTitle)
                        .foregroundColor(.orange)
                    Text(error)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding()
            } else if monitor.displayItems.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "bus")
                        .font(.largeTitle)
                        .foregroundColor(.secondary)
                    Text(config.stationCode.isEmpty
                         ? "No station configured. Open Settings to get started."
                         : "No upcoming arrivals for tracked lines.")
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .padding()
            } else {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        HStack {
                            Text("Line")
                                .frame(width: 60, alignment: .leading)
                            Text("Destination")
                                .frame(maxWidth: .infinity, alignment: .leading)
                            Text("Arriving in")
                                .frame(width: 100, alignment: .trailing)
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundColor(.secondary)
                        .padding(.horizontal)
                        .padding(.vertical, 6)

                        Divider()

                        ForEach(monitor.displayItems) { item in
                            ArrivalRowView(item: item)
                            Divider().padding(.leading)
                        }
                    }
                }
            }
        }
        .frame(minWidth: 450, minHeight: 300)
    }
}

// MARK: - Arrival Row

struct ArrivalRowView: View {
    let item: BusDisplayItem

    var body: some View {
        HStack {
            Text(item.lineName)
                .font(.system(.body, design: .monospaced).weight(.medium))
                .frame(width: 60, alignment: .leading)

            Text(item.destination)
                .frame(maxWidth: .infinity, alignment: .leading)
                .lineLimit(1)

            HStack(spacing: 4) {
                Text("\(item.minutes) min")
                    .font(.system(.body, design: .monospaced))
                if item.isNear { Text("⚠️") }
            }
            .frame(width: 100, alignment: .trailing)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(item.isNear ? Color.orange.opacity(0.1) : Color.clear)
        .foregroundColor(item.isNear ? .orange : .primary)
    }
}
