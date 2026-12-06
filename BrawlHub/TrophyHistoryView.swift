import SwiftUI
import Charts

struct HistoryPoint: Decodable, Identifiable {
    let time: Int
    let trophies: Int
    var id: Int { time }
    var date: Date { Date(timeIntervalSince1970: TimeInterval(time)) }
}

// Affichée seulement s'il y a au moins deux points à tracer
struct TrophyHistoryCard: View {
    let tag: String
    @State private var points: [HistoryPoint] = []

    var body: some View {
        Group {
            if points.count >= 2 {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Évolution des trophées")
                        .font(.headline)
                    Chart(points) { p in
                        LineMark(
                            x: .value("Date", p.date),
                            y: .value("Trophées", p.trophies)
                        )
                        PointMark(
                            x: .value("Date", p.date),
                            y: .value("Trophées", p.trophies)
                        )
                    }
                    .frame(height: 180)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 16).fill(Color.white.opacity(0.06)))
            }
        }
        .task { await load() }
    }

    private func load() async {
        let clean = tag.uppercased().replacingOccurrences(of: "#", with: "")
        if let res = try? await RealDataAPI.fetch("/player/\(clean)/history", type: ListResponse<HistoryPoint>.self) {
            points = res.list
        }
    }
}
