import SwiftUI

// Image robuste : placeholder si pas d'URL, si erreur, ou pendant le chargement
struct BrawlerImage: View {
    let urlString: String?
    var contentMode: ContentMode = .fit

    var body: some View {
        if let url = urlString.flatMap({ URL(string: $0) }) {
            AsyncImage(url: url) { phase in
                switch phase {
                case .success(let image):
                    image
                        .resizable()
                        .aspectRatio(contentMode: contentMode)
                case .failure:
                    placeholder(icon: "exclamationmark.triangle")
                default:
                    ProgressView().tint(.yellow)
                }
            }
        } else {
            placeholder(icon: "person.fill")
        }
    }

    private func placeholder(icon: String) -> some View {
        ZStack {
            Color.white.opacity(0.06)
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.white.opacity(0.35))
        }
    }
}

struct BrawlerListView: View {
    @StateObject private var store = BrawlerStore()
    @State private var search = ""

    private let columns = [GridItem(.adaptive(minimum: 110), spacing: 12)]
    private let background = Color(red: 0.07, green: 0.07, blue: 0.12)

    var filtered: [Brawler] {
        search.isEmpty ? store.brawlers
            : store.brawlers.filter { $0.name.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        NavigationStack {
            Group {
                if store.loading && store.brawlers.isEmpty {
                    ProgressView().tint(.yellow)
                } else if let error = store.error, store.brawlers.isEmpty {
                    VStack(spacing: 12) {
                        Text(error)
                            .multilineTextAlignment(.center)
                        Button("Réessayer") {
                            Task { await store.load() }
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.yellow)
                    }
                    .padding()
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(filtered) { b in
                                NavigationLink(destination: BrawlerDetailView(brawler: b)) {
                                    BrawlerCard(brawler: b)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding()
                    }
                }
            }
            .background(background.ignoresSafeArea())
            .navigationTitle("Brawlers")
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Chercher un brawler")
            .task { if store.brawlers.isEmpty { await store.load() } }
            .refreshable { await store.load() }
        }
    }
}

struct BrawlerCard: View {
    let brawler: Brawler

    var body: some View {
        VStack(spacing: 8) {
            BrawlerImage(urlString: brawler.imageUrl)
                .frame(height: 86)
            Text(brawler.displayName)
                .font(.subheadline.bold())
                .lineLimit(1)
            if let cls = brawler.brawlerClass?.name {
                Text(cls)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color.white.opacity(0.06))
        )
        .overlay(alignment: .top) {
            RoundedRectangle(cornerRadius: 2)
                .fill(brawler.rarityColor)
                .frame(height: 3)
                .padding(.horizontal, 12)
        }
    }
}
