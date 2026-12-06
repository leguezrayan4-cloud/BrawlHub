import SwiftUI

struct GameModesView: View {
    @StateObject private var store = ModesStore()
    @State private var search = ""

    var filtered: [ServerMode] {
        search.isEmpty ? store.modes
            : store.modes.filter { $0.name.localizedCaseInsensitiveContains(search) }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Color(red: 0.07, green: 0.07, blue: 0.12).ignoresSafeArea()
                List {
                    if let error = store.error {
                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(.orange)
                    }
                    ForEach(filtered) { mode in
                        Section {
                            if let description = mode.description, !description.isEmpty {
                                Text(description)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                            }
                            ForEach(store.maps(for: mode)) { map in
                                NavigationLink(destination: MapDetailView(map: map, mode: mode)) {
                                    MapRow(map: map)
                                }
                                .hapticTap()
                            }
                        } header: {
                            HStack(spacing: 8) {
                                Image(systemName: "gamecontroller.fill")
                                    .foregroundStyle(.yellow)
                                Text(mode.name)
                            }
                        }
                    }
                }
                .scrollContentBackground(.hidden)
                .overlay {
                    if store.loading && store.modes.isEmpty {
                        ProgressView()
                    }
                }
            }
            .navigationTitle("Modes")
            .searchable(text: $search, prompt: "Chercher un mode")
            .task { await store.load() }
            .refreshable { await store.load() }
        }
    }
}

struct MapThumb: View {
    let urlString: String?

    var body: some View {
        AsyncImage(url: urlString.flatMap { URL(string: $0) }) { phase in
            switch phase {
            case .success(let image):
                image.resizable().scaledToFill()
            default:
                Color.white.opacity(0.08)
                    .overlay(
                        Image(systemName: "map.fill")
                            .foregroundStyle(.white.opacity(0.4))
                    )
            }
        }
    }
}

struct MapRow: View {
    let map: ServerMap

    var body: some View {
        HStack(spacing: 12) {
            MapThumb(urlString: map.imageUrl)
                .frame(width: 72, height: 48)
                .clipShape(RoundedRectangle(cornerRadius: 10))
            VStack(alignment: .leading, spacing: 2) {
                Text(map.name)
                    .font(.subheadline.bold())
                Text(map.gameMode ?? "")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct MapDetailView: View {
    let map: ServerMap
    let mode: ServerMode

    var body: some View {
        ZStack {
            Color(red: 0.07, green: 0.07, blue: 0.12).ignoresSafeArea()
            VStack(spacing: 24) {
                MapThumb(urlString: map.imageUrl)
                    .frame(height: 220)
                    .clipShape(RoundedRectangle(cornerRadius: 20))
                    .padding(.horizontal)

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "gamecontroller.fill")
                            .foregroundStyle(.yellow)
                        Text(mode.name)
                            .font(.headline)
                            .foregroundStyle(.secondary)
                    }
                    Text(map.name)
                        .font(.title2.bold())
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal)

                Spacer()
            }
            .padding(.top)
        }
        .navigationTitle(map.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}
