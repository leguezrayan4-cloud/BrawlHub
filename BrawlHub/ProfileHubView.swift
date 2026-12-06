import SwiftUI
import UserNotifications

struct ProfileHubView: View {
    @State private var savedPlayerTag = Keychain.load(key: "savedPlayerTag") ?? ""
    @AppStorage("onboardingDone") var onboardingDone = true
    @AppStorage("hapticsEnabled") var hapticsEnabled = true
    @AppStorage("appearance") private var appearance = 0
    @State private var showSearch = false
    @State private var showAccount = false
    @State private var confirmClear = false
    @State private var lastUpdate: Date?

    // Historique des tags consultés
    @State private var tagHistory: [String] = []

    var body: some View {
        NavigationStack {
            List {
                // — Mon profil
                Section {
                    NavigationLink {
                        ProfileSettingsView(tag: $savedPlayerTag)
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "person.crop.circle.fill")
                                .font(.system(size: 40)).foregroundStyle(.yellow)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(savedPlayerTag.isEmpty ? "Lier mon tag" : "#\(savedPlayerTag)").font(.headline)
                                Text(savedPlayerTag.isEmpty ? "Ajoute ton tag Brawl Stars" : "Profil, stats et brawlers")
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                } header: { Text("Mon profil") }

                // — Joueurs : recherche + historique des tags
                Section {
                    Button {
                        Haptics.tap(); showSearch = true
                    } label: { Label("Rechercher un joueur", systemImage: "magnifyingglass") }

                    if !tagHistory.isEmpty {
                        NavigationLink {
                            TagHistoryView(history: $tagHistory)
                        } label: {
                            Label("Tags récents (\(tagHistory.count))", systemImage: "clock.arrow.circlepath")
                        }
                    }
                } header: { Text("Joueurs") }

                // — Alertes
                Section {
                    NavigationLink {
                        NotificationSettingsView()
                    } label: { Label("Notifications", systemImage: "bell.badge") }
                } header: { Text("Alertes") }

                // — Affichage
                Section {
                    Picker("Thème", selection: $appearance) {
                        Text("Système").tag(0)
                        Text("Clair").tag(1)
                        Text("Sombre").tag(2)
                    }
                    Toggle(isOn: $hapticsEnabled) {
                        Label("Vibrations", systemImage: "iphone.radiowaves.left.and.right")
                    }.tint(.yellow)
                } header: { Text("Affichage") }

                // — Application
                Section {
                    Button { Haptics.tap(); showAccount = true } label: {
                        Label("Compte BrawlHub", systemImage: "person.crop.circle")
                    }
                    Button { Haptics.impact(.soft); onboardingDone = false } label: {
                        Label("Revoir l'introduction", systemImage: "arrow.counterclockwise")
                    }
                } header: { Text("Application") }

                // — Données
                Section {
                    if let lastUpdate {
                        LabeledContent {
                            Text(lastUpdate, style: .relative)
                        } label: {
                            Text("Données mises à jour")
                        }
                    }
                    Button("Vider le cache et recharger", role: .destructive) {
                        confirmClear = true
                    }
                } header: { Text("Données") } footer: {
                    Text("Le cache permet d'utiliser l'app hors ligne.")
                }

                // — À propos
                Section {
                    LabeledContent("Version", value: "1.0")
                    LabeledContent("Données", value: "API Brawl Stars et Brawlify")
                } header: { Text("À propos") }
            }
            .navigationTitle("Réglages")
            .onAppear {
                savedPlayerTag = Keychain.load(key: "savedPlayerTag") ?? ""
                lastUpdate = CacheManager.lastUpdated("/brawlers")
                tagHistory = TagHistory.all()
            }
            .sheet(isPresented: $showSearch) {
                PlayerView(initialTag: savedPlayerTag)
            }
            .sheet(isPresented: $showAccount) {
                AccountView()
            }
            .confirmationDialog("Vider le cache ?", isPresented: $confirmClear, titleVisibility: .visible) {
                Button("Vider et recharger", role: .destructive) {
                    CacheManager.clearAll()
                    lastUpdate = nil
                    Haptics.warning()
                }
                Button("Annuler", role: .cancel) {}
            } message: {
                Text("Les données seront téléchargées à nouveau au prochain lancement.")
            }
        }
    }
}

// Vue d'historique des tags consultés (point 14)
struct TagHistoryView: View {
    @Binding var history: [String]
    @State private var showClearConfirm = false

    var body: some View {
        List {
            ForEach(history, id: \.self) { tag in
                NavigationLink(destination: PlayerView(initialTag: tag)) {
                    Label("#\(tag)", systemImage: "person.fill")
                }
                .swipeActions(edge: .trailing) {
                    Button(role: .destructive) {
                        TagHistory.remove(tag)
                        history = TagHistory.all()
                    } label: { Label("Supprimer", systemImage: "trash") }
                }
            }
        }
        .navigationTitle("Tags récents")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Effacer tout") { showClearConfirm = true }
                    .foregroundStyle(.red)
            }
        }
        .confirmationDialog("Effacer l'historique ?", isPresented: $showClearConfirm, titleVisibility: .visible) {
            Button("Effacer", role: .destructive) {
                TagHistory.clear(); history = []
            }
            Button("Annuler", role: .cancel) {}
        }
    }
}

// Sous-réglages « Notifications »
struct NotificationSettingsView: View {
    @AppStorage(NotifKey.trophies) private var trophies = true
    @AppStorage(NotifKey.updates) private var updates = true
    @AppStorage(NotifKey.newBrawlers) private var newBrawlers = true
    @State private var status: UNAuthorizationStatus = .notDetermined

    var body: some View {
        List {
            Section {
                Toggle("Changements de trophées", isOn: $trophies).tint(.yellow)
                    .onChange(of: trophies) { on in
                        if on { Task { _ = await Notifier.requestPermission(); await refresh() } }
                    }
                Toggle("Nouvelles mises à jour", isOn: $updates).tint(.yellow)
                    .onChange(of: updates) { on in
                        if on { Task { _ = await Notifier.requestPermission(); await refresh() } }
                    }
                Toggle("Nouveaux brawlers", isOn: $newBrawlers).tint(.yellow)
                    .onChange(of: newBrawlers) { on in
                        if on { Task { _ = await Notifier.requestPermission(); await refresh() } }
                    }
            } header: { Text("Catégories") } footer: {
                Text("Une alerte par changement détecté à l'ouverture de l'app. Jamais une alerte par partie.")
            }

            Section {
                LabeledContent("Autorisation iPhone", value: statusText)
                if status == .notDetermined {
                    Button("Autoriser les notifications") {
                        Task { _ = await Notifier.requestPermission(); await refresh() }
                    }
                }
            } header: { Text("Système") } footer: {
                if status == .denied {
                    Text("Les notifications sont refusées. Active-les dans Réglages iPhone › BrawlHub.")
                }
            }
        }
        .navigationTitle("Notifications")
        .task { await refresh() }
    }

    private func refresh() async { status = await Notifier.status() }

    private var statusText: String {
        switch status {
        case .authorized, .provisional, .ephemeral: return "Autorisées"
        case .denied: return "Refusées"
        default: return "Non demandées"
        }
    }
}

// Sous-réglages « Mon profil »
struct ProfileSettingsView: View {
    @Binding var tag: String
    @State private var input = ""
    @State private var showProfile = false
    @State private var confirmRemove = false

    var body: some View {
        List {
            if tag.isEmpty {
                Section {
                    TextField("#XXXXXXXX", text: $input)
                        .textInputAutocapitalization(.characters).autocorrectionDisabled()
                    Button("Lier ce tag") { save() }.disabled(cleaned(input).isEmpty)
                } header: { Text("Lier mon tag Brawl Stars") } footer: {
                    Text("Ton tag est conservé dans le trousseau iPhone.")
                }
            } else {
                Section {
                    LabeledContent("Tag", value: "#\(tag)")
                    Button { Haptics.tap(); showProfile = true } label: {
                        Label("Voir mon profil et mes stats", systemImage: "chart.bar.fill")
                    }
                } header: { Text("Mon compte") }

                Section {
                    TextField("Nouveau tag", text: $input)
                        .textInputAutocapitalization(.characters).autocorrectionDisabled()
                    Button("Enregistrer le nouveau tag") { save() }.disabled(cleaned(input).isEmpty)
                } header: { Text("Changer de tag") }

                Section {
                    Button("Supprimer le tag lié", role: .destructive) { confirmRemove = true }
                }
            }
        }
        .navigationTitle("Mon profil")
        .onAppear { input = tag }
        .sheet(isPresented: $showProfile) { PlayerView(initialTag: tag) }
        .confirmationDialog("Supprimer le tag lié ?", isPresented: $confirmRemove, titleVisibility: .visible) {
            Button("Supprimer", role: .destructive) { remove() }
            Button("Annuler", role: .cancel) {}
        } message: { Text("Tes stats ne seront plus affichées dans l'app.") }
    }

    private func cleaned(_ text: String) -> String {
        text.uppercased().replacingOccurrences(of: "#", with: "").trimmingCharacters(in: .whitespaces)
    }
    private func save() {
        let clean = cleaned(input)
        guard !clean.isEmpty else { return }
        tag = clean; Keychain.save(clean, key: "savedPlayerTag"); input = clean; Haptics.success()
    }
    private func remove() {
        tag = ""; Keychain.save("", key: "savedPlayerTag"); input = ""; Haptics.warning()
    }
}
