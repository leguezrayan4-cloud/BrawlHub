import SwiftUI

struct RecentStats {
    let games: Int
    let wins: Int
    let trophyChange: Int
}

struct BrawlerDetailView: View {
    let brawler: Brawler

    @State private var tag: String = Keychain.load(key: "savedPlayerTag") ?? ""
    @State private var profile: PlayerProfile?
    @State private var recent: RecentStats?
    @State private var loading = false
    @State private var statsError: String?
    @State private var selectedSkin: Brawler.Ability?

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
                abilitiesCard(title: "Star Powers", items: brawler.starPowers ?? [])
                abilitiesCard(title: "Gadgets", items: brawler.gadgets ?? [])
                abilitiesCard(title: "Hypercharges", items: brawler.hypercharges ?? [])
                skinsCard
            }
            .padding()
        }
        .background(background.ignoresSafeArea())
        .navigationTitle(brawler.displayName)
        .navigationBarTitleDisplayMode(.inline)
        .task { await loadStats() }
        .sheet(item: $selectedSkin) { skin in
            SkinSheet(skin: skin)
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
            infoRow("Date de sortie", brawler.releaseDate ?? "Non renseignée")
            infoRow("Skins", "\((brawler.skins ?? []).count)")
            infoRow("Star Powers", "\((brawler.starPowers ?? []).count)")
            infoRow("Gadgets", "\((brawler.gadgets ?? []).count)")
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

    private func abilitiesCard(title: String, items: [Brawler.Ability]) -> some View {
        Group {
            if !items.isEmpty {
                VStack(alignment: .leading, spacing: 14) {
                    Text(title)
                        .font(.headline)
                    ForEach(items) { item in
                        HStack(alignment: .top, spacing: 12) {
                            BrawlerImage(urlString: item.imageUrl)
                                .frame(width: 44, height: 44)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(item.name)
                                    .font(.subheadline.bold())
                                if let description = item.description, !description.isEmpty {
                                    Text(description)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(cardBackground)
            }
        }
    }

    private var skinsCard: some View {
        let skins = brawler.skins ?? []
        return VStack(alignment: .leading, spacing: 12) {
            Text("Skins (\(skins.count))")
                .font(.headline)
            if skins.isEmpty {
                Text("Aucun skin renseigné par la source de données.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 100), spacing: 10)], spacing: 10) {
                    ForEach(skins) { skin in
                        Button {
                            Haptics.tap()
                            selectedSkin = skin
                        } label: {
                            VStack(spacing: 6) {
                                BrawlerImage(urlString: skin.imageUrl)
                                    .frame(height: 80)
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
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(cardBackground)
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
            profile = try await client.player(tag: tag)
            let log = try await client.battlelog(tag: tag)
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

struct SkinSheet: View {
    let skin: Brawler.Ability

    var body: some View {
        VStack(spacing: 16) {
            BrawlerImage(urlString: skin.imageUrl)
                .frame(height: 240)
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
