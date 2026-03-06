import SwiftUI

struct MenuBarView: View {
    @ObservedObject private var monitor = MonitorService.shared
    @ObservedObject private var config = ConfigStore.shared

    var onShowArrivals: () -> Void
    var onShowSettings: () -> Void
    var onQuit: () -> Void

    private let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                Image(systemName: "bus.fill")
                    .foregroundColor(.accentColor)
                Text("Next Bus")
                    .font(.headline)
                Spacer()
                if let updated = monitor.lastUpdated {
                    Text(timeFormatter.string(from: updated))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)

            Divider()

            // Bus list
            if let error = monitor.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundColor(.red)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
            } else if monitor.displayItems.isEmpty {
                Text(config.stationCode.isEmpty ? "Configure a station in Settings." : "No upcoming buses.")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
            } else {
                ForEach(nextItemPerLine()) { item in
                    BusRowView(item: item)
                }
            }

            Divider()

            // Action buttons
            HStack(spacing: 4) {
                Button("Arrivals") { onShowArrivals() }
                    .buttonStyle(.plain)
                    .foregroundColor(.accentColor)
                Spacer()
                Button("Settings…") { onShowSettings() }
                    .buttonStyle(.plain)
                Spacer()
                Button {
                    config.notificationsEnabled.toggle()
                } label: {
                    Image(systemName: config.notificationsEnabled ? "bell.fill" : "bell.slash.fill")
                        .foregroundColor(config.notificationsEnabled ? .primary : .secondary)
                }
                .buttonStyle(.plain)
                .help(config.notificationsEnabled ? "Disable notifications" : "Enable notifications")
                Spacer()
                Button("Quit") { onQuit() }
                    .buttonStyle(.plain)
                    .foregroundColor(.red)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
        .frame(width: 280)
    }

    private func nextItemPerLine() -> [BusDisplayItem] {
        var seen = Set<String>()
        var result: [BusDisplayItem] = []
        for line in config.trackedLines {
            if let item = monitor.displayItems.first(where: { $0.lineName == line && !seen.contains(line) }) {
                seen.insert(line)
                result.append(item)
            }
        }
        return result
    }
}

// MARK: - Row

struct BusRowView: View {
    let item: BusDisplayItem

    var body: some View {
        HStack {
            Text("Line \(item.lineName)")
                .font(.system(.body, design: .monospaced))
                .frame(width: 70, alignment: .leading)

            Text("→")
                .foregroundColor(.secondary)

            Text(item.destination)
                .lineLimit(1)
                .foregroundColor(.primary)

            Spacer()

            Text("\(item.minutes) min")
                .font(.system(.body, design: .monospaced))
                .foregroundColor(item.isNear ? .orange : .primary)
                .bold(item.isNear)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 5)
        .background(item.isNear ? Color.orange.opacity(0.08) : Color.clear)
    }
}
