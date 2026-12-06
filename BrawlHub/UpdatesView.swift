import SwiftUI

struct UpdatesView: View {
    @StateObject private var store = UpdatesStore()
    @State private var search = ""

    private let background = Color(red: 0.07, green: 0.07, blue: 0.12)

    var filtered: [ServerUpdate] {
        search.isEmpty ? store.updates
            : store.updates.filter {
                $0.title.localizedCaseInsensitiveContains(search) ||
                $0.version.localizedCaseInsensitiveContains(search)
            }
    }

    var body: some View {
        NavigationStack {
            List {
                if let error = store.error {
                    Text(error)
                        .font(.footnote)
                        .foregroundStyle(.orange)
                }
                ForEach(filtered) { update in
                    NavigationLink(destination: UpdateDetailView(update: update)) {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(update.title)
                                    .font(.headline)
                                Spacer()
                                if !update.version.isEmpty {
                                    Text("v\(update.version)")
                                        .font(.caption.bold())
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(Color.yellow.opacity(0.2))
                                        .foregroundStyle(.yellow)
                                        .clipShape(Capsule())
                                }
                            }
                            Text(update.date)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            if !update.summary.isEmpty {
                                Text(update.summary)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(background.ignoresSafeArea())
            .overlay {
                if store.loading && store.updates.isEmpty {
                    ProgressView()
                }
            }
            .navigationTitle("Mises à jour")
            .searchable(text: $search, placement: .navigationBarDrawer(displayMode: .always), prompt: "Chercher une mise à jour")
            .task { await store.load() }
            .refreshable { await store.load() }
        }
    }
}

struct UpdateDetailView: View {
    let update: ServerUpdate

    var body: some View {
        ZStack {
            Color(red: 0.07, green: 0.07, blue: 0.12).ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(update.title)
                                .font(.title2.bold())
                            Text(update.date)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if !update.version.isEmpty {
                            Text("v\(update.version)")
                                .font(.headline.bold())
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.yellow.opacity(0.2))
                                .foregroundStyle(.yellow)
                                .clipShape(Capsule())
                        }
                    }

                    if !update.summary.isEmpty {
                        Text(update.summary)
                            .font(.body)
                            .foregroundStyle(.secondary)
                    }

                    if !update.details.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Nouveautés")
                                .font(.headline)
                            ForEach(update.details, id: \.self) { line in
                                HStack(alignment: .top, spacing: 10) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.yellow)
                                    Text(line)
                                        .font(.subheadline)
                                }
                            }
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.white.opacity(0.06))
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    }

                    if let urlString = update.url, let link = URL(string: urlString) {
                        Link(destination: link) {
                            Label("Lire les notes officielles", systemImage: "safari")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.yellow)
                                .foregroundStyle(.black)
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .navigationTitle("Détail")
        .navigationBarTitleDisplayMode(.inline)
    }
}
