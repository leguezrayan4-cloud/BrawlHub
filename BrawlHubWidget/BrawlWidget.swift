import WidgetKit
import SwiftUI
import Intents

// WidgetKit — target séparée « BrawlHubWidget » à ajouter dans Xcode
// File › New › Target › Widget Extension, nom : BrawlHubWidget

struct BrawlEntry: TimelineEntry {
    let date: Date
    let brawlerName: String
    let brawlerImageURL: String?
    let trophies: Int?
    let mapName: String?
}

struct BrawlProvider: TimelineProvider {
    func placeholder(in context: Context) -> BrawlEntry {
        BrawlEntry(date: Date(), brawlerName: "Shelly", brawlerImageURL: nil, trophies: 850, mapName: "Caverne creuse")
    }

    func getSnapshot(in context: Context, completion: @escaping (BrawlEntry) -> Void) {
        completion(placeholder(in: context))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<BrawlEntry>) -> Void) {
        Task {
            let entry = await loadEntry()
            // Rafraîchissement toutes les heures
            let next = Calendar.current.date(byAdding: .hour, value: 1, to: Date())!
            completion(Timeline(entries: [entry], policy: .after(next)))
        }
    }

    private func loadEntry() async -> BrawlEntry {
        // On lit le tag depuis App Group (UserDefaults partagé entre l'app et le widget)
        let sharedDefaults = UserDefaults(suiteName: "group.com.example.brawlhub")
        let tag = sharedDefaults?.string(forKey: "savedPlayerTag") ?? ""
        let serverURL = sharedDefaults?.string(forKey: "serverURL") ?? "https://slider-crazed-latch.ngrok-free.dev"

        guard !tag.isEmpty,
              let url = URL(string: "\(serverURL)/player/\(tag)"),
              let data = try? await URLSession.shared.data(from: url).0,
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        else {
            return BrawlEntry(date: Date(), brawlerName: "—", brawlerImageURL: nil, trophies: nil, mapName: nil)
        }

        // Brawler le plus haut
        let brawlers = json["brawlers"] as? [[String: Any]] ?? []
        let best = brawlers.max { ($0["trophies"] as? Int ?? 0) < ($1["trophies"] as? Int ?? 0) }
        let name = (best?["name"] as? String ?? "").capitalized
        let id = best?["id"] as? Int
        let trophies = best?["trophies"] as? Int
        let imageURL = id.map { "https://cdn.brawlify.com/brawlers/borderless/\($0).png" }

        return BrawlEntry(date: Date(), brawlerName: name, brawlerImageURL: imageURL, trophies: trophies, mapName: nil)
    }
}

struct BrawlWidgetEntryView: View {
    var entry: BrawlEntry
    @Environment(\.widgetFamily) var family

    var body: some View {
        ZStack {
            Color(red: 0.07, green: 0.07, blue: 0.12)
            VStack(spacing: 6) {
                if let urlStr = entry.brawlerImageURL, let url = URL(string: urlStr) {
                    AsyncImage(url: url) { phase in
                        if case .success(let img) = phase {
                            img.resizable().aspectRatio(contentMode: .fit)
                        } else {
                            Color.clear
                        }
                    }
                    .frame(width: family == .systemSmall ? 60 : 80, height: family == .systemSmall ? 60 : 80)
                }
                Text(entry.brawlerName)
                    .font(.headline.bold())
                    .foregroundStyle(.white)
                    .lineLimit(1)
                if let t = entry.trophies {
                    Text("🏆 \(t)")
                        .font(.caption.bold())
                        .foregroundStyle(.yellow)
                }
                Text("BrawlHub")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .padding(8)
        }
    }
}

@main
struct BrawlHubWidget: Widget {
    let kind: String = "BrawlHubWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: BrawlProvider()) { entry in
            BrawlWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("BrawlHub")
        .description("Ton brawler le plus haut et ses trophées.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}
