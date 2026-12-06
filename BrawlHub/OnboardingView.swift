import SwiftUI

struct OnboardingView: View {
    @AppStorage("onboardingDone") var onboardingDone = false
    @State private var page = 0
    // Verrou : empêche les taps multiples pendant la transition
    @State private var isAnimating = false
    @State private var tagInput = ""
    @FocusState private var tagFocused: Bool

    private let background = Color(red: 0.07, green: 0.07, blue: 0.12)
    private let lastPage = 5

    var body: some View {
        ZStack(alignment: .topTrailing) {
            background.ignoresSafeArea()

            TabView(selection: $page) {
                introPage(
                    icon: "gamecontroller.fill",
                    title: "Bienvenue sur\nBrawlHub",
                    text: "Ton compagnon pour Brawl Stars : stats, modes, cartes et mises à jour, au même endroit."
                ).tag(0)

                introPage(
                    icon: "square.grid.2x2.fill",
                    title: "Tous les\nbrawlers",
                    text: "Icônes officielles, Star Powers, Gadgets et Hypercharges. Touche un élément pour voir son détail."
                ).tag(1)

                introPage(
                    icon: "person.crop.circle.fill",
                    title: "Tes stats\nen direct",
                    text: "Lie ton tag : trophées, records, brawler le plus haut, et tes dernières parties avec chaque brawler."
                ).tag(2)

                introPage(
                    icon: "map.fill",
                    title: "Modes\net cartes",
                    text: "Déplie un mode pour voir ses cartes et leur image."
                ).tag(3)

                introPage(
                    icon: "newspaper.fill",
                    title: "Mises à jour\net IA",
                    text: "Les notes officielles de Supercell, et l'IA pour poser tes questions sur les brawlers."
                ).tag(4)

                tagPage.tag(5)
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            // Désactive le swipe manuel pour éviter les conflits avec l'animation
            .disabled(isAnimating)
            .onChange(of: page) { newPage in
                Haptics.selection()
                // Ferme le clavier dès qu'on quitte la page du tag
                if newPage != lastPage {
                    tagFocused = false
                    UIApplication.shared.sendAction(
                        #selector(UIResponder.resignFirstResponder),
                        to: nil, from: nil, for: nil
                    )
                }
            }

            if page < lastPage {
                Button("Passer") {
                    Haptics.impact(.soft)
                    tagFocused = false
                    UIApplication.shared.sendAction(
                        #selector(UIResponder.resignFirstResponder),
                        to: nil, from: nil, for: nil
                    )
                    onboardingDone = true
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding()
            }
        }
    }

    private func advance() {
        guard !isAnimating else { return }
        isAnimating = true
        withAnimation(.easeInOut(duration: 0.35)) {
            page += 1
        }
        // Déverrouille après la durée de l'animation
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            isAnimating = false
        }
    }

    private func introPage(icon: String, title: String, text: String) -> some View {
        VStack(spacing: 28) {
            Spacer()
            Image(systemName: icon)
                .font(.system(size: 72))
                .foregroundStyle(.yellow)
            Text(title)
                .font(.system(size: 34, weight: .black))
                .multilineTextAlignment(.center)
            Text(text)
                .font(.title3)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            Spacer()
            Button {
                Haptics.impact(.medium)
                advance()
            } label: {
                Text("Suivant")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.yellow)
                    .foregroundStyle(.black)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .padding(.horizontal, 40)
            .padding(.bottom, 40)
            // Désactive visuellement le bouton pendant l'animation
            .disabled(isAnimating)
        }
        .padding()
    }

    private var tagPage: some View {
        VStack(spacing: 24) {
            Spacer()
            Image(systemName: "person.crop.circle.badge.plus")
                .font(.system(size: 72))
                .foregroundStyle(.yellow)
            Text("Ton tag\nBrawl Stars")
                .font(.system(size: 34, weight: .black))
                .multilineTextAlignment(.center)
            Text("Lie ton compte pour voir tes stats. Tu peux le faire plus tard dans Réglages.")
                .font(.title3)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 24)
            TextField("#XXXXXXXX", text: $tagInput)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
                .focused($tagFocused)
                .padding()
                .background(Color.white.opacity(0.08))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal, 40)
            Spacer()
            VStack(spacing: 12) {
                Button {
                    // Ferme le clavier avant de continuer
                    tagFocused = false
                    UIApplication.shared.sendAction(
                        #selector(UIResponder.resignFirstResponder),
                        to: nil, from: nil, for: nil
                    )
                    let clean = tagInput.uppercased().replacingOccurrences(of: "#", with: "").trimmingCharacters(in: .whitespaces)
                    if !clean.isEmpty {
                        Keychain.save(clean, key: "savedPlayerTag")
                    }
                    Haptics.success()
                    onboardingDone = true
                } label: {
                    Text(tagInput.trimmingCharacters(in: .whitespaces).isEmpty ? "Commencer" : "C'est parti !")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.yellow)
                        .foregroundStyle(.black)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .padding(.horizontal, 40)
            }
            .padding(.bottom, 40)
        }
        .padding()
    }
}
