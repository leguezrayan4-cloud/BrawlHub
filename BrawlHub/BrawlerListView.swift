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
                    image.resizable().aspectRatio(contentMode: contentMode)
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
            Image(systemName: icon).font(.title2).foregroundStyle(.white.opacity(0.35))
        }
    }
}

enum BrawlerSort: String, CaseIterable, Identifiable {
    case name, rarity, brawlerClass, trophies
    var id: String { rawValue }
    var label: String {
        switch self {
        case .name:         return "Nom"
        case .rarity:       return "Rareté"
        case .brawlerClass: return "Classe"
        case .trophies:     return "Trophées"
        }
    }
}

private let rarityOrder: [String: Int] = [
    "starting brawler": 0, "common": 1, "rare": 2, "super rare": 3,
    "epic": 4, "mythic": 5, "legendary": 6
]

struct BrawlerListView: View {
    var onCompare: () -> Void = {}

    @StateObject private var store = BrawlerStore()
    @State private var search = ""
    @State private var sort: BrawlerSort = .name
    @State private var classFilter = ""
    @State private var rarityFilter = ""
    @State private var onlyFavorites = false
    @AppStorage(Favorites.key) private var favRaw = ""
    @State private var ownedMap: [Int: Int] = [:]

    private let columns = [GridItem(.adaptive(minimum: 110), spacing: 12)]
    private let background = Color(red: 0.07, green: 0.07, blue: 0.12)
    private var favorites: Set<Int> { Favorites.parse(favRaw) }

    private var classes: [String] {
        Array(Set(store.brawlers.compactMap { $0.brawlerClass?.name })).sorted()
    }
    private var rarities: [String] {
        Array(Set(store.brawlers.compactMap { $0.rarity?.name }))
            .sorted { (rarityOrder[$0.lowercased()] ?? 99) < (rarityOrder[$1.lowercased()] ?? 99) }
    }

    // Recherche dans nom, Star Powers, Gadgets, Hypercharges
    private var visible: [Brawler] {
        var list = store.brawlers
        if !search.isEmpty {
            list = list.filter { b in
                b.name.localizedCaseInsensitiveContains(search)
                || (b.starPowers ?? []).contains { $0.name.localizedCaseInsensitiveContains(search) }
                || (b.gadgets ?? []).contains { $0.name.localizedCaseInsensitiveContains(search) }
                || (b.hypercharges ?? []).contains { $0.name.localizedCaseInsensitiveContains(search) }
            }
        }
        if !classFilter.isEmpty { list = list.filter { $0.brawlerClass?.name == classFilter } }
        if !rarityFilter.isEmpty { list = list.filter { $0.rarity?.name == rarityFilter } }
        if onlyFavorites { list = list.filter { favorites.contains($0.id) } }
        switch sort {
        case .name:         list.sort { $0.name < $1.name }
        case .rarity:       list.sort { (rarityOrder[$0.rarity?.name?.lowercased() ?? ""] ?? 99) < (rarityOrder[$1.rarity?.name?.lowercased() ?? ""] ?? 99) }
        case .brawlerClass: list.sort { ($0.brawlerClass?.name ?? "") < ($1.brawlerClass?.name ?? "") }
        case .trophies:     list.sort { (ownedMap[$0.id] ?? -1) > (ownedMap[$1.id] ?? -1) }
        }
        return list
    }

    var body: some View {
        NavigationStack {
            ZStack {
                background.ignoresSafeArea()
                Group {
                if store.loading && store.brawlers.isEmpty {
                    ProgressView().tint(.yellow)
                } else if let error = store.error, store.brawlers.isEmpty {
                    VStack(spacing: 12) {
                        Text(error).multilineTextAlignment(.center)
                        Button("Réessayer") { Task { await store.load() } }
                            .buttonStyle(.borderedProminent).tint(.yellow)
                    }.padding()
                } else {
                    ScrollView {
                        LazyVGrid(columns: columns, spacing: 12) {
                            ForEach(visible) { b in
                                NavigationLink(destination: BrawlerDetailView(brawler: b)) {
                                    BrawlerCard(brawler: b, isFavorite: favorites.contains(b.id), trophies: ownedMap[b.id])
                                }.buttonStyle(.plain)
                            }
                        }.padding()
                        if let date = CacheManager.lastUpdated("/brawlers") {
                            Text("Données mises à jour \(date, style: .relative)")
                                .font(.caption2).foregroundStyle(.secondary).padding(.bottom)
                        }
                    }
                }
                }
            }
            .navigationTitle("Brawlers")
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always),
                        prompt: "Chercher un brawler, gadget, star power…")
            .toolbar {
                ToolbarItemGroup(placement: .primaryAction) {
                    Button(action: onCompare) {
                        Image(systemName: "arrow.left.arrow.right")
                    }
                    .accessibilityLabel("Comparer des brawlers")
                    .accessibilityHint("Ouvre la comparaison de deux brawlers")

                    Menu {
                        Section("Trier par") {
                            Picker("Tri", selection: $sort) {
                                ForEach(BrawlerSort.allCases) { o in Text(o.label).tag(o) }
                            }
                        }
                        Section("Classe") {
                            Picker("Classe", selection: $classFilter) {
                                Text("Toutes").tag("")
                                ForEach(classes, id: \.self) { c in Text(c).tag(c) }
                            }
                        }
                        Section("Rareté") {
                            Picker("Rareté", selection: $rarityFilter) {
                                Text("Toutes").tag("")
                                ForEach(rarities, id: \.self) { r in Text(r.capitalized).tag(r) }
                            }
                        }
                        Toggle("Favoris seulement", isOn: $onlyFavorites)
                    } label: { Image(systemName: "line.3.horizontal.decrease.circle") }
                }
            }
            .task {
                if store.brawlers.isEmpty { await store.load() }
                await loadOwned()
            }
            .refreshable { await store.load(); await loadOwned() }
        }
    }

    private func loadOwned() async {
        let tag = Keychain.load(key: "savedPlayerTag") ?? ""
        guard !tag.isEmpty else { return }
        if let snap = try? await PlayerRepository.shared.load(tag: tag) {
            var map: [Int: Int] = [:]
            for b in snap.profile.brawlerList { map[b.id] = b.trophies ?? 0 }
            ownedMap = map
        }
    }
}

struct BrawlerCard: View {
    let brawler: Brawler
    var isFavorite: Bool = false
    var trophies: Int? = nil

    var body: some View {
        VStack(spacing: 8) {
            BrawlerImage(urlString: brawler.imageUrl).frame(height: 86)
            Text(brawler.displayName).font(.subheadline.bold()).lineLimit(1).minimumScaleFactor(0.8)
            if let cls = brawler.brawlerClass?.name {
                Text(cls).font(.caption2).foregroundStyle(.secondary)
            }
            if let t = trophies {
                Text("🏆 \(t)").font(.caption2.bold()).foregroundStyle(.yellow)
            }
        }
        .padding(10).frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 14).fill(Color.white.opacity(0.06)))
        .overlay(alignment: .top) {
            RoundedRectangle(cornerRadius: 2).fill(brawler.rarityColor).frame(height: 3).padding(.horizontal, 12)
        }
        .overlay(alignment: .topTrailing) {
            if isFavorite {
                Image(systemName: "star.fill").font(.caption).foregroundStyle(.yellow).padding(8)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(brawler.displayName), \(brawler.rarity?.name ?? ""), \(brawler.brawlerClass?.name ?? "")\(trophies.map { ", \($0) trophées" } ?? "")")
    }
}
