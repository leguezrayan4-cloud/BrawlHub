import SwiftUI

// Comparaison côte à côte de deux brawlers (point 9)
struct BrawlerCompareView: View {
    @Environment(\.dismiss) private var dismiss

    @StateObject private var store = BrawlerStore()
    @State private var leftId: Int? = nil
    @State private var rightId: Int? = nil
    @State private var showPickerFor: Side? = nil
    @AppStorage(Favorites.key) private var favRaw = ""

    private let background = Color(red: 0.07, green: 0.07, blue: 0.12)

    enum Side { case left, right }

    private var left: Brawler? { store.brawlers.first { $0.id == leftId } }
    private var right: Brawler? { store.brawlers.first { $0.id == rightId } }

    var body: some View {
        NavigationStack {
            ZStack {
                background.ignoresSafeArea()
                VStack(spacing: 0) {
                    // — Sélecteurs
                    HStack(spacing: 12) {
                        pickerButton(side: .left, brawler: left)
                        Image(systemName: "arrow.left.arrow.right")
                            .font(.title2.bold()).foregroundStyle(.yellow)
                        pickerButton(side: .right, brawler: right)
                    }
                    .padding()

                    if let l = left, let r = right {
                        ScrollView {
                            compareBody(l, r)
                                .padding(.horizontal)
                                .padding(.bottom)
                        }
                    } else {
                        Spacer()
                        Text("Choisis deux brawlers pour les comparer")
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                            .padding()
                        Spacer()
                    }
                }
            }
            .navigationTitle("Comparer")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Fermer") { dismiss() }
                }
            }
            .task { if store.brawlers.isEmpty { await store.load() } }
            .sheet(item: $showPickerFor) { side in
                BrawlerPickerSheet(brawlers: store.brawlers, currentId: side == .left ? leftId : rightId) { chosen in
                    if side == .left { leftId = chosen } else { rightId = chosen }
                    showPickerFor = nil
                }
            }
        }
    }

    private func pickerButton(side: Side, brawler: Brawler?) -> some View {
        Button { Haptics.tap(); showPickerFor = side } label: {
            VStack(spacing: 6) {
                if let b = brawler {
                    BrawlerImage(urlString: b.imageUrl).frame(width: 60, height: 60)
                    Text(b.displayName).font(.caption.bold()).lineLimit(1)
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.08)).frame(width: 60, height: 60)
                        Image(systemName: "plus").font(.title2).foregroundStyle(.yellow)
                    }
                    Text("Choisir").font(.caption).foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func compareBody(_ l: Brawler, _ r: Brawler) -> some View {
        VStack(spacing: 16) {
            compareRow(label: "Rareté", lVal: l.rarity?.name?.capitalized ?? "—", rVal: r.rarity?.name?.capitalized ?? "—")
            compareRow(label: "Classe", lVal: l.brawlerClass?.name ?? "—", rVal: r.brawlerClass?.name ?? "—")
            compareRow(label: "Date de sortie", lVal: l.releaseDate ?? "—", rVal: r.releaseDate ?? "—")
            compareRow(label: "Star Powers", lVal: "\(l.starPowers?.count ?? 0)", rVal: "\(r.starPowers?.count ?? 0)")
            compareRow(label: "Gadgets", lVal: "\(l.gadgets?.count ?? 0)", rVal: "\(r.gadgets?.count ?? 0)")
            compareRow(label: "Hypercharges", lVal: "\(l.hypercharges?.count ?? 0)", rVal: "\(r.hypercharges?.count ?? 0)")
            compareRow(label: "Skins", lVal: "\(l.skins?.count ?? 0)", rVal: "\(r.skins?.count ?? 0)")
        }
    }

    private func compareRow(label: String, lVal: String, rVal: String) -> some View {
        VStack(spacing: 4) {
            Text(label).font(.caption).foregroundStyle(.secondary)
            HStack {
                Text(lVal).font(.subheadline.bold()).frame(maxWidth: .infinity)
                Divider().frame(height: 20)
                Text(rVal).font(.subheadline.bold()).frame(maxWidth: .infinity)
            }
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.06)))
    }
}

extension BrawlerCompareView.Side: Identifiable {
    var id: Int { self == .left ? 0 : 1 }
}

struct BrawlerPickerSheet: View {
    let brawlers: [Brawler]
    let currentId: Int?
    let onSelect: (Int) -> Void

    @State private var search = ""

    private var filtered: [Brawler] {
        search.isEmpty ? brawlers.sorted { $0.name < $1.name }
            : brawlers.filter { $0.name.localizedCaseInsensitiveContains(search) }.sorted { $0.name < $1.name }
    }

    var body: some View {
        NavigationStack {
            List(filtered) { b in
                Button {
                    Haptics.tap()
                    onSelect(b.id)
                } label: {
                    HStack(spacing: 12) {
                        BrawlerImage(urlString: b.imageUrl).frame(width: 44, height: 44)
                        Text(b.displayName).font(.subheadline.bold()).foregroundStyle(.primary)
                        Spacer()
                        if b.id == currentId {
                            Image(systemName: "checkmark").foregroundStyle(.yellow)
                        }
                    }
                }
                .buttonStyle(.plain)
            }
            .searchable(text: $search, prompt: "Chercher un brawler")
            .navigationTitle("Choisir un brawler")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}
