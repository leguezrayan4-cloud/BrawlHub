import SwiftUI

struct GameModesView: View {
    @StateObject private var store = ModesStore()
    @State private var search = ""
    @State private var expanded: Set<Int> = []

    private let background = Color(red: 0.07, green: 0.07, blue: 0.12)

    var filtered: [ServerMode] {
        search.isEmpty ? store.modes
            : store.modes.filter { $0.name.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        NavigationStack {
            List {
                if let error = store.error {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.orange)
                }
                ForEach(filtered) { mode in
                    Section {
                        Button {
                            withAnimation(.easeInOut(duration: 0.25)) {
                                toggle(mode.id)
                            }
                        } label: {
                            HStack {
                                Text(mode.name)
                                    .font(.headline)
                                    .foregroundStyle(.white)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.secondary)
                                    .rotationEffect(.degrees(isOpen(mode.id) ? 90 : 0))
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)

                        if isOpen(mode.id) {
                            if let description = mode.description, !description.isEmpty {
                                Text(description)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            ForEach(store.maps(for: mode)) { map in
                                NavigationLink(destination: MapDetailView(map: map, mode: mode)) {
                                    MapRow(map: map)
                                }
                            }
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(background.ignoresSafeArea())
            .overlay {
                if store.loading && store.modes.isEmpty {
                    ProgressView()
                }
            }
            .navigationTitle("Modes")
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Chercher un mode")
            .task { await store.load() }
            .refreshable { await store.load() }
            // Note : store.load() est déjà protégé par guard !loading
        }
    }

    private func isOpen(_ id: Int) -> Bool {
        expanded.contains(id)
    }

    private func toggle(_ id: Int) {
        if expanded.contains(id) {
            expanded.remove(id)
        } else {
            expanded.insert(id)
        }
    }
}

struct MapThumb: View {
    let urlString: String

    var body: some View {
        AsyncImage(url: URL(string: urlString)) { phase in
            switch phase {
            case .success(let image):
                image
                    .resizable()
                    .aspectRatio(contentMode: .fit)
            case .failure:
                Color.white.opacity(0.06)
            default:
                ProgressView().tint(.yellow)
            }
        }
    }
}

struct MapRow: View {
    let map: ServerMap

    var body: some View {
        HStack(spacing: 12) {
            if let url = map.imageUrl {
                MapThumb(urlString: url)
                    .frame(width: 96, height: 64)
                    .background(Color.white.opacity(0.04))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            Text(map.name)
                .font(.subheadline.bold())
        }
        .padding(.vertical, 2)
    }
}

struct MapDetailView: View {
    let map: ServerMap
    let mode: ServerMode

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if let url = map.imageUrl {
                    MapThumb(urlString: url)
                        .frame(maxWidth: .infinity, minHeight: 120)
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                }
                VStack(alignment: .leading, spacing: 8) {
                    Text(mode.name)
                        .font(.headline)
                        .foregroundStyle(.secondary)
                    Text(map.name)
                        .font(.title2.bold())
                }
            }
            .padding()
        }
        .background(Color(red: 0.07, green: 0.07, blue: 0.12).ignoresSafeArea())
        .navigationTitle(map.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}
