import SwiftUI

struct PlayerProfile: Decodable {
    let tag: String
    let name: String
    let trophies: Int
    let highestTrophies: Int?
    let expLevel: Int?
    let expPoints: Int?
    let soloVictories: Int?
    let duoVictories: Int?
    let threeVsThreeVictories: Int?
    let bestRoboRumbleTime: Int?
    let bestTimeAsBigBrawler: Int?
    let club: Club?
    let brawlers: [OwnedBrawler]?

    enum CodingKeys: String, CodingKey {
        case tag, name, trophies, highestTrophies, expLevel, expPoints
        case soloVictories, duoVictories
        case threeVsThreeVictories = "3vs3Victories"
        case bestRoboRumbleTime, bestTimeAsBigBrawler, club, brawlers
    }

    struct Club: Decodable { let name: String?; let tag: String? }

    struct OwnedBrawler: Decodable, Identifiable {
        let id: Int
        let name: String
        let power: Int?
        let rank: Int?
        let trophies: Int?
        let highestTrophies: Int?
    }
}

extension PlayerProfile {
    var displayTag: String { tag.hasPrefix("#") ? tag : "#" + tag }
    var levelScore: Double { min(10, Double(expLevel ?? 0) / 100) }
    var brawlerList: [OwnedBrawler] { brawlers ?? [] }
    var maxedCount: Int { brawlerList.filter { ($0.power ?? 0) == 11 }.count }
    var totalBrawlerTrophies: Int { brawlerList.reduce(0) { $0 + ($1.trophies ?? 0) } }
    var averagePower: Double {
        guard !brawlerList.isEmpty else { return 0 }
        return Double(brawlerList.reduce(0) { $0 + ($1.power ?? 0) }) / Double(brawlerList.count)
    }
    var sortedBrawlers: [OwnedBrawler] {
        brawlerList.sorted { ($0.trophies ?? 0) > ($1.trophies ?? 0) }
    }
}

func formatSeconds(_ value: Int?) -> String {
    guard let value = value else { return "—" }
    return "\(value) s"
}

struct PlayerView: View {
    var initialTag: String = ""

    @State private var tag = ""
    @State private var profile: PlayerProfile?
    @State private var loading = false
    @State private var errorText: String?
    @State private var lastFetched: Date? = nil
    @FocusState private var fieldFocused: Bool

    private let background = Color(red: 0.07, green: 0.07, blue: 0.12)
    private var history: [String] { TagHistory.all() }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    searchRow

                    // Historique des tags consultés
                    if profile == nil && !loading {
                        historySection
                    }

                    if loading {
                        ProgressView().tint(.yellow)
                    }
                    if let errorText {
                        Text(errorText).foregroundStyle(.red).font(.footnote)
                    }
                    if let profile {
                        // Date de dernière mise à jour
                        if let fetched = lastFetched {
                            HStack {
                                Image(systemName: "clock").font(.caption2)
                                Text("Mis à jour \(fetched, style: .relative)")
                                    .font(.caption2)
                            }
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        }

                        header(profile)
                        levelCard(profile)
                        statsGrid(profile)
                        highestCard(profile)
                        TrophyHistoryCard(tag: profile.tag)
                        brawlersCard(profile)
                    }
                }
                .padding()
            }
            .scrollDismissesKeyboard(.interactively)
            .background(background.ignoresSafeArea())
            .navigationTitle("Joueur")
            .dismissKeyboardOnTap()
            .refreshable {
                if !tag.isEmpty { await refreshProfile() }
            }
            .onAppear {
                if tag.isEmpty, !initialTag.isEmpty {
                    tag = initialTag
                    search()
                }
            }
        }
    }

    // MARK: - Sections

    private var searchRow: some View {
        HStack(spacing: 10) {
            TextField("#TAG du joueur", text: $tag)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .focused($fieldFocused)
                .onSubmit { search() }
                .padding(12)
                .background(Color.white.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 12))

            Button("Chercher") {
                Haptics.impact(.medium)
                search()
            }
            .buttonStyle(.borderedProminent)
            .tint(.yellow)
            .disabled(tag.trimmingCharacters(in: .whitespaces).isEmpty || loading)
        }
    }

    @ViewBuilder
    private var historySection: some View {
        let hist = TagHistory.all()
        if !hist.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Tags récents")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(hist, id: \.self) { t in
                            Button {
                                Haptics.tap()
                                tag = t
                                search()
                            } label: {
                                Text("#\(t)")
                                    .font(.caption.bold())
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(Color.yellow.opacity(0.15))
                                    .foregroundStyle(.yellow)
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private var cardBackground: some View {
        RoundedRectangle(cornerRadius: 16).fill(Color.white.opacity(0.06))
    }

    private func header(_ p: PlayerProfile) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(p.name).font(.title.bold())
            Text(p.displayTag).font(.footnote).foregroundStyle(.secondary)
            if let club = p.club?.name, !club.isEmpty {
                Label(club, systemImage: "person.3.fill").font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(cardBackground)
    }

    private func levelCard(_ p: PlayerProfile) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Niveau").font(.headline)
            HStack(alignment: .firstTextBaseline) {
                Text("\(p.expLevel ?? 0)").font(.largeTitle.bold())
                Spacer()
                Text(String(format: "%.1f / 10", p.levelScore)).font(.title3.bold()).foregroundStyle(.yellow)
            }
            ProgressView(value: p.levelScore, total: 10).tint(.yellow)
            Text("Note BrawlHub : niveau ÷ 100, plafonné à 10. Indicateur maison.").font(.caption2).foregroundStyle(.secondary)
            if let xp = p.expPoints { Text("XP : \(xp)").font(.caption).foregroundStyle(.secondary) }
        }
        .padding().frame(maxWidth: .infinity, alignment: .leading).background(cardBackground)
    }

    private func statsGrid(_ p: PlayerProfile) -> some View {
        let columns = [GridItem(.flexible()), GridItem(.flexible())]
        return LazyVGrid(columns: columns, spacing: 12) {
            tile("Trophées", "\(p.trophies)")
            tile("Record", "\(p.highestTrophies ?? 0)")
            tile("Victoires 3v3", "\(p.threeVsThreeVictories ?? 0)")
            tile("Victoires solo", "\(p.soloVictories ?? 0)")
            tile("Victoires duo", "\(p.duoVictories ?? 0)")
            tile("Brawlers débloqués", "\(p.brawlerList.count)")
            tile("Brawlers au max (P11)", "\(p.maxedCount)")
            tile("Puissance moyenne", String(format: "%.1f", p.averagePower))
            tile("Trophées brawlers", "\(p.totalBrawlerTrophies)")
            tile("Robo Rumble (meilleur)", formatSeconds(p.bestRoboRumbleTime))
            tile("Big Brawler (meilleur)", formatSeconds(p.bestTimeAsBigBrawler))
        }
    }

    private func tile(_ label: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(value).font(.title3.bold())
            Text(label).font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity).padding().background(cardBackground)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label) : \(value)")
    }

    private func highestCard(_ p: PlayerProfile) -> some View {
        Group {
            if let best = p.sortedBrawlers.first {
                NavigationLink(destination: BrawlerLookupView(brawlerId: best.id)) {
                    HStack(spacing: 14) {
                        BrawlerImage(urlString: brawlerIconURL(best.id)).frame(width: 64, height: 64)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Ton brawler le plus haut").font(.caption).foregroundStyle(.secondary)
                            Text(best.name.capitalized).font(.headline).foregroundStyle(.white)
                            Text("🏆 \(best.trophies ?? 0) · P\(best.power ?? 0)").font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Image(systemName: "chevron.right").foregroundStyle(.secondary)
                    }
                    .padding().frame(maxWidth: .infinity, alignment: .leading).background(cardBackground)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func brawlersCard(_ p: PlayerProfile) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Tous les brawlers (\(p.brawlerList.count))").font(.headline)
            ForEach(p.sortedBrawlers) { b in
                NavigationLink(destination: BrawlerLookupView(brawlerId: b.id)) {
                    HStack(spacing: 12) {
                        BrawlerImage(urlString: brawlerIconURL(b.id)).frame(width: 44, height: 44)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(b.name.capitalized).font(.subheadline.bold()).foregroundStyle(.white)
                            Text("P\(b.power ?? 0) · Record \(b.highestTrophies ?? 0)").font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("🏆 \(b.trophies ?? 0)").font(.subheadline)
                        Image(systemName: "chevron.right").font(.caption).foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
                .buttonStyle(.plain)
                Divider()
            }
        }
        .padding().frame(maxWidth: .infinity, alignment: .leading).background(cardBackground)
    }

    // MARK: - Actions

    private func search() {
        fieldFocused = false
        let clean = tag.trimmingCharacters(in: .whitespaces)
        guard !clean.isEmpty, !loading else { return }
        loading = true
        errorText = nil
        profile = nil
        Task {
            do {
                let snap = try await PlayerRepository.shared.load(tag: clean)
                profile = snap.profile
                lastFetched = Date()
                TagHistory.push(clean)
                Haptics.success()
            } catch {
                Haptics.error()
                errorText = (error as? LocalizedError)?.errorDescription ?? "Une erreur est survenue."
            }
            loading = false
        }
    }

    private func refreshProfile() async {
        let clean = tag.trimmingCharacters(in: .whitespaces)
        guard !clean.isEmpty else { return }
        do {
            let snap = try await PlayerRepository.shared.load(tag: clean)
            profile = snap.profile
            lastFetched = Date()
        } catch {
            errorText = (error as? LocalizedError)?.errorDescription ?? "Une erreur est survenue."
        }
    }
}
