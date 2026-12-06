import SwiftUI

// Onglet « Réglages », façon réglages iOS : une liste de sections,
// chaque ligne ouvre une page de sous-réglages.
struct ProfileHubView: View {
    @State private var savedPlayerTag = Keychain.load(key: "savedPlayerTag") ?? ""
    @AppStorage("onboardingDone") var onboardingDone = true
    @AppStorage("hapticsEnabled") var hapticsEnabled = true
    @State private var showSearch = false
    @State private var showAccount = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink {
                        ProfileSettingsView(tag: $savedPlayerTag)
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: "person.crop.circle.fill")
                                .font(.system(size: 40))
                                .foregroundStyle(.yellow)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(savedPlayerTag.isEmpty ? "Lier mon tag" : "#\(savedPlayerTag)")
                                    .font(.headline)
                                Text(savedPlayerTag.isEmpty ? "Ajoute ton tag Brawl Stars" : "Profil, stats et brawlers")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                } header: {
                    Text("Mon profil")
                }

                Section {
                    Button {
                        Haptics.tap()
                        showSearch = true
                    } label: {
                        Label("Rechercher un joueur", systemImage: "magnifyingglass")
                    }
                } header: {
                    Text("Joueurs")
                }

                Section {
                    Button {
                        Haptics.tap()
                        showAccount = true
                    } label: {
                        Label("Compte BrawlHub", systemImage: "person.crop.circle")
                    }
                    Toggle(isOn: $hapticsEnabled) {
                        Label("Vibrations", systemImage: "iphone.radiowaves.left.and.right")
                    }
                    .tint(.yellow)
                    Button {
                        Haptics.impact(.soft)
                        onboardingDone = false
                    } label: {
                        Label("Revoir l'introduction", systemImage: "arrow.counterclockwise")
                    }
                } header: {
                    Text("Application")
                }

                Section {
                    LabeledContent("Version", value: "1.0")
                    LabeledContent("Données", value: "API Brawl Stars et Brawlify")
                } header: {
                    Text("À propos")
                }
            }
            .navigationTitle("Réglages")
            .onAppear {
                savedPlayerTag = Keychain.load(key: "savedPlayerTag") ?? ""
            }
            .sheet(isPresented: $showSearch) {
                PlayerView(initialTag: savedPlayerTag)
            }
            .sheet(isPresented: $showAccount) {
                AccountView()
            }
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
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                    Button("Lier ce tag") {
                        save()
                    }
                    .disabled(cleaned(input).isEmpty)
                } header: {
                    Text("Lier mon tag Brawl Stars")
                } footer: {
                    Text("Ton tag est conservé dans le trousseau iPhone, il reste même si tu désinstalles l'application.")
                }
            } else {
                Section {
                    LabeledContent("Tag", value: "#\(tag)")
                    Button {
                        Haptics.tap()
                        showProfile = true
                    } label: {
                        Label("Voir mon profil et mes stats", systemImage: "chart.bar.fill")
                    }
                } header: {
                    Text("Mon compte")
                }

                Section {
                    TextField("Nouveau tag", text: $input)
                        .textInputAutocapitalization(.characters)
                        .autocorrectionDisabled()
                    Button("Enregistrer le nouveau tag") {
                        save()
                    }
                    .disabled(cleaned(input).isEmpty)
                } header: {
                    Text("Changer de tag")
                }

                Section {
                    Button("Supprimer le tag lié", role: .destructive) {
                        confirmRemove = true
                    }
                }
            }
        }
        .navigationTitle("Mon profil")
        .onAppear { input = tag }
        .sheet(isPresented: $showProfile) {
            PlayerView(initialTag: tag)
        }
        .confirmationDialog("Supprimer le tag lié ?", isPresented: $confirmRemove, titleVisibility: .visible) {
            Button("Supprimer", role: .destructive) {
                remove()
            }
            Button("Annuler", role: .cancel) {}
        } message: {
            Text("Tes stats ne seront plus affichées dans l'app.")
        }
    }

    private func cleaned(_ text: String) -> String {
        text.uppercased()
            .replacingOccurrences(of: "#", with: "")
            .trimmingCharacters(in: .whitespaces)
    }

    private func save() {
        let clean = cleaned(input)
        guard !clean.isEmpty else { return }
        tag = clean
        Keychain.save(clean, key: "savedPlayerTag")
        input = clean
        Haptics.success()
    }

    private func remove() {
        tag = ""
        Keychain.save("", key: "savedPlayerTag")
        input = ""
        Haptics.warning()
    }
}
