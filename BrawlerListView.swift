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

enum BrawlerSort: String, CaseIterable, Identifiable {
    case name, rarity, brawlerClass

    var id: String { rawValue }

    var label: String {
        switch self {
        case .name: return "Nom"
        case .rarity: return "Rareté"
        case .brawlerClass: return "Classe"
        }
    }
}

struct BrawlerListView: View {
    @StateObject private var store = BrawlerStore()
    @State private var search = ""
    @State private var sort: BrawlerSort = .name
    @State private var classFilter = ""
    @State private var onlyFavorites = false
    @AppStorage(Favorites.key) private var favRaw = ""

    private let columns = [GridItem(.adaptive(minimum: 110), spacing: 12)]
    private let background = Color(red: 0.07, green: 0.07, blue: 0.12)

    private var favorites: Set<Int> { Favorites.parse(favRaw) }

    private var classes: [String] {
        Array(Set(store.brawlers.compactMap { $0.brawlerClass?.name })).sorted()
    }

    private var visible: [Brawler] {
        var list = store.brawlers
        if !search.isEmpty {
            list = list.filter { $0.name.localizedCaseInsensitiveContains(search) }
        }
        if !classFilter.isEmpty {
            list = list.filter { $0.brawlerClass?.name == classFilter }
        }
        if onlyFavorites {
            list = list.filter { favorites.contains($0.id) }
        }
        switch sort {
        case .name:
            list.sort { $0.name < $1.name }
        case .rarity:
            list.sort { ($0.rarity?.name ?? "") < ($1.rarity?.name ?? "") }
        case .brawlerClass:
            list.sort { ($0.brawlerClass?.name ?? "") < ($1.brawlerClass?.name ?? "") }
        }
        return list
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
                            ForEach(visible) { b in
                                NavigationLink(destination: BrawlerDetailView(brawler: b)) {
                                    BrawlerCard(brawler: b, isFavorite: favorites.contains(b.id))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding()

                        if let date = CacheManager.lastUpdated("/brawlers") {
                            Text("Données mises à jour \(date, style: .relative)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                                .padding(.bottom)
                        }
                    }
                }
            }
            .background(background.ignoresSafeArea())
            .navigationTitle("Brawlers")
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Chercher un brawler")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Menu {
                        Picker("Trier", selection: $sort) {
                            ForEach(BrawlerSort.allCases) { option in
                                Text(option.label).tag(option)
                            }
                        }
                        Picker("Classe", selection: $classFilter) {
                            Text("Toutes").tag("")
                            ForEach(classes, id: \.self) { c in
                                Text(c).tag(c)
                            }
                        }
                        Toggle("Favoris seulement", isOn: $onlyFavorites)
                    } label: {
                        Image(systemName: "line.3.horizontal.decrease.circle")
                    }
                }
            }
            .task { if store.brawlers.isEmpty { await store.load() } }
            .refreshable { await store.load() }
        }
    }
}

struct BrawlerCard: View {
    let brawler: Brawler
    var isFavorite: Bool = false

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
        .overlay(alignment: .topTrailing) {
            if isFavorite {
                Image(systemName: "star.fill")
                    .font(.caption)
                    .foregroundStyle(.yellow)
                    .padding(8)
            }
        }
    }
}
