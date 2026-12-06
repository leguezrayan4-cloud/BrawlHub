import SwiftUI

// Icône officielle d'un brawler (CDN Brawlify), à partir de son identifiant
func brawlerIconURL(_ id: Int) -> String {
    "https://cdn.brawlify.com/brawlers/borderless/\(id).png"
}

// Référence légère vers un Star Power, un Gadget ou une Hypercharge (navigation par valeur, plus fiable)
struct AbilityRef: Hashable {
    let name: String
    let description: String?
    let imageUrl: String?
    let kind: String
    let brawlerName: String
}

struct RecentStats {
    let games: Int
    let wins: Int
    let trophyChange: Int
}

// Ouvre la fiche d'un brawler à partir de son identifiant (utilisé depuis le profil)
struct BrawlerLookupView: View {
    let brawlerId: Int

    @State private var brawler: Brawler?
    @State private var errorText: String?

    var body: some View {
        Group {
            if let brawler {
                BrawlerDetailView(brawler: brawler)
            } else if let errorText {
                VStack(spacing: 12) {
                    Text(errorText)
                        .multilineTextAlignment(.center)
                    Button("Réessayer") {
                        Task { await load() }
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.yellow)
                }
                .padding()
            } else {
                ProgressView().tint(.yellow)
            }
        }
        .background(Color(red: 0.07, green: 0.07, blue: 0.12).ignoresSafeArea())
        .task { await load() }
    }

    private func load() async {
        errorText = nil
        do {
            let res = try await RealDataAPI.fetch("/brawlers", type: ListResponse<Brawler>.self)
            if let found = res.list.first(where: { $0.id == brawlerId }) {
                brawler = found
            } else {
                errorText = "Ce brawler n'est pas dans la liste."
            }
        } catch {
            errorText = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
    }
}

struct BrawlerDetailView: View {
    let brawler: Brawler

    @State private var tag: String = Keychain.load(key: "savedPlayerTag") ?? ""
    @State private var profile: PlayerProfile?
    @State private var recent: RecentStats?
    @State private var loading = false
    @State private var statsError: String?
    @State private var selectedSkin: Brawler.Ability?
    @AppStorage(Favorites.key) private var favRaw = ""

    private let client = ServerClient()
    private let background = Color(red: 0.07, green: 0.07, blue: 0.12)
    private let twoColumns = [GridItem(.flexible()), GridItem(.flexible())]

    private var owned: PlayerProfile.OwnedBrawler? {
        profile?.brawlerList.first(where: { $0.id == brawler.id })
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                hero
                infoCard
                myStatsCard
                abilitiesCard(title: "Star Powers", items: brawler.starPowers ?? [], accentColor: .yellow, icon: "star.fill")
                abilitiesCard(title: "Gadgets", items: brawler.gadgets ?? [], accentColor: .cyan, icon: "wrench.and.screwdriver.fill")
                abilitiesCard(title: "Hypercharge", items: brawler.hypercharges ?? [], accentColor: .purple, icon: "bolt.fill")
                skinsCard
            }
            .padding()
        }
        .background(background.ignoresSafeArea())
        .navigationTitle(brawler.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .task { await loadStats() }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    Haptics.impact(.light)
                    Favorites.toggle(brawler.id)
                } label: {
                    Image(systemName: Favorites.parse(favRaw).contains(brawler.id) ? "star.fill" : "star")
                }
            }
        }
        .sheet(item: $selectedSkin) { skin in
            SkinSheet(skin: skin)
        }
        .navigationDestination(for: AbilityRef.self) { ref in
            AbilityDetailView(ref: ref)
        }
    }

    // MARK: - Sections

    private var hero: some View {
        VStack(spacing: 12) {
            BrawlerImage(urlString: brawler.imageUrl)
                .frame(width: 160, height: 160)
            HStack(spacing: 8) {
                if let rarity = brawler.rarity?.name {
                    badge(rarity, color: brawler.rarityColor)
                }
                if let cls = brawler.brawlerClass?.name {
                    badge(cls, color: .yellow)
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var infoCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("À propos")
                .font(.headline)
            if let description = brawler.description, !description.isEmpty {
                Text(description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            if let date = brawler.releaseDate, !date.isEmpty {
                infoRow("Date de sortie", date)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBackground)
    }

    private var myStatsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Mon compte")
                .font(.headline)

            if tag.isEmpty {
                Text("Lie ton tag Brawl Stars dans Réglages › Mon profil pour voir tes stats sur \(brawler.displayName).")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else if loading {
                ProgressView().tint(.yellow)
            } else if let statsError {
                Text(statsError)
                    .font(.footnote)
                    .foregroundStyle(.red)
            } else if profile != nil {
                if let o = owned {
                    LazyVGrid(columns: twoColumns, spacing: 10) {
                        statTile("Trophées", "\(o.trophies ?? 0)")
                        statTile("Record", "\(o.highestTrophies ?? 0)")
                        statTile("Puissance", "P\(o.power ?? 0)")
                        statTile("Rang", o.rank.map { "\($0)" } ?? "—")
                    }
                } else {
                    Text("Tu n'as pas encore débloqué \(brawler.displayName).")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                if let r = recent {
                    Divider()
                    Text("Dernières parties")
                        .font(.subheadline.bold())
                    LazyVGrid(columns: twoColumns, spacing: 10) {
                        statTile("Parties", "\(r.games)")
                        statTile("Victoires", "\(r.wins)")
                        statTile("Taux de victoire", r.games > 0 ? "\(r.wins * 100 / r.games) %" : "—")
                        statTile("Trophées gagnés", "\(r.trophyChange >= 0 ? "+" : "")\(r.trophyChange)")
                    }
                    Text("L'API Brawl Stars ne garde que les 25 dernières parties. Le total de parties par brawler n'est donc pas disponible.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBackground)
    }

    // Une ligne par Star Power / Gadget / Hypercharge.
    // Cliquable seulement s'il y a quelque chose à montrer (description ou image).
    @ViewBuilder
    private func abilitiesCard(title: String, items: [Brawler.Ability], accentColor: Color = .yellow, icon: String = "star.fill") -> some View {
        if !items.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                // En-tête coloré avec icône distinctive
                HStack(spacing: 8) {
                    Image(systemName: icon)
                        .font(.subheadline.bold())
                        .foregroundStyle(accentColor)
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(accentColor)
                }
                .padding(.bottom, 8)

                ForEach(items) { item in
                    abilityRow(item, kind: title, accentColor: accentColor)
                    if item.id != items.last?.id {
                        Divider()
                    }
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.white.opacity(0.06))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(accentColor.opacity(0.25), lineWidth: 1)
                    )
            )
        }
    }

    @ViewBuilder
    private func abilityRow(_ item: Brawler.Ability, kind: String, accentColor: Color = .yellow) -> some View {
        let hasDetail = (item.description?.isEmpty == false) || item.imageUrl != nil
        HStack(spacing: 12) {
            if let url = item.imageUrl {
                BrawlerImage(urlString: url)
                    .frame(width: 44, height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            Text(item.name)
                .font(.subheadline.bold())
                .foregroundStyle(.white)
            Spacer()
            if hasDetail {
                Image(systemName: "chevron.right")
                    .font(.caption.bold())
                    .foregroundStyle(accentColor.opacity(0.7))
            }
        }
        .padding(.vertical, 8)
        .contentShape(Rectangle())
        .modifier(OptionalLink(
            enabled: hasDetail,
            value: AbilityRef(
                name: item.name,
                description: item.description,
                imageUrl: item.imageUrl,
                kind: kind,
                brawlerName: brawler.displayName
            )
        ))
    }

    // Affiché seulement si la source fournit des skins
    @ViewBuilder
    private var skinsCard: some View {
        let skins = brawler.skins ?? []
        if !skins.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("Skins (\(skins.count))")
                    .font(.headline)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 10)], spacing: 10) {
                    ForEach(skins) { skin in
                        Button {
                            Haptics.tap()
                            selectedSkin = skin
                        } label: {
                            VStack(spacing: 6) {
                                if let url = skin.imageUrl {
                                    BrawlerImage(urlString: url)
                                        .frame(height: 80)
                                }
                                Text(skin.name)
                                    .font(.caption.bold())
                                    .lineLimit(2)
                                    .multilineTextAlignment(.center)
                            }
                            .padding(8)
                            .frame(maxWidth: .infinity)
                            .background(cardBackground)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(cardBackground)
        }
    }

    // MARK: - Helpers

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 16).fill(Color.white.opacity(0.06))
    }

    private func badge(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.caption.bold())
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(color.opacity(0.25))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }

    private func infoRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .bold()
        }
        .font(.subheadline)
    }

    private func statTile(_ label: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3.bold())
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.06)))
    }

    // MARK: - Données du joueur

    private func loadStats() async {
        guard !tag.isEmpty else { return }
        loading = true
        statsError = nil
        do {
            let snap = try await PlayerRepository.shared.load(tag: tag)
            profile = snap.profile
            let log = snap.battles
            recent = computeRecent(log, cleanTag: tag.uppercased().replacingOccurrences(of: "#", with: ""))
        } catch {
            statsError = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
        }
        loading = false
    }

    private func computeRecent(_ log: BattleLog, cleanTag: String) -> RecentStats {
        var games = 0
        var wins = 0
        var trophies = 0
        for item in log.items {
            let teamPlayers = (item.battle.teams ?? []).flatMap { $0 }
            let all = teamPlayers + (item.battle.players ?? [])
            guard let me = all.first(where: {
                ($0.tag ?? "").replacingOccurrences(of: "#", with: "") == cleanTag
            }) else { continue }
            guard let used = me.brawler, used.id == brawler.id else { continue }
            games += 1
            if item.battle.result == "victory" { wins += 1 }
            trophies += item.battle.trophyChange ?? 0
        }
        return RecentStats(games: games, wins: wins, trophyChange: trophies)
    }
}

// Fiche d'un Star Power, d'un Gadget ou d'une Hypercharge
struct AbilityDetailView: View {
    let ref: AbilityRef

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                if let url = ref.imageUrl {
                    BrawlerImage(urlString: url)
                        .frame(height: 180)
                }
                Text(ref.name)
                    .font(.title.bold())
                    .multilineTextAlignment(.center)
                Text("\(ref.kind) · \(ref.brawlerName)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if let description = ref.description, !description.isEmpty {
                    Text(description)
                        .font(.body)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .background(RoundedRectangle(cornerRadius: 16).fill(Color.white.opacity(0.06)))
                }
            }
            .padding()
        }
        .background(Color(red: 0.07, green: 0.07, blue: 0.12).ignoresSafeArea())
        .navigationTitle(ref.kind)
        .navigationBarTitleDisplayMode(.inline)
    }
}

// Lien seulement si la ligne a un contenu à montrer
struct OptionalLink<V: Hashable>: ViewModifier {
    let enabled: Bool
    let value: V

    func body(content: Content) -> some View {
        if enabled {
            NavigationLink(value: value) {
                content
            }
            .buttonStyle(.plain)
        } else {
            content
        }
    }
}

struct SkinSheet: View {
    let skin: Brawler.Ability

    var body: some View {
        VStack(spacing: 16) {
            if let url = skin.imageUrl {
                BrawlerImage(urlString: url)
                    .frame(height: 240)
            }
            Text(skin.name)
                .font(.title2.bold())
                .multilineTextAlignment(.center)
            if let description = skin.description, !description.isEmpty {
                Text(description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            Spacer()
        }
        .padding()
        .frame(maxWidth: .infinity)
        .background(Color(red: 0.07, green: 0.07, blue: 0.12).ignoresSafeArea())
        .presentationDetents([.medium, .large])
    }
}
