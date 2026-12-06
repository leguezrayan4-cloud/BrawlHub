import SwiftUI

struct MainTabView: View {
    @State private var selection = 0

    var body: some View {
        TabView(selection: $selection) {
            BrawlerListView()
                .tabItem { Label("Brawlers", systemImage: "square.grid.2x2") }
                .tag(0)

            GameModesView()
                .tabItem { Label("Modes", systemImage: "map") }
                .tag(1)

            UpdatesView()
                .tabItem { Label("Mises à jour", systemImage: "newspaper") }
                .tag(2)

            BrawlerCompareView()
                .tabItem { Label("Comparer", systemImage: "arrow.left.arrow.right.square") }
                .tag(3)

            AIView()
                .tabItem { Label("IA", systemImage: "sparkles") }
                .tag(4)

            ProfileHubView()
                .tabItem { Label("Réglages", systemImage: "gearshape.fill") }
                .tag(5)
        }
        .onChange(of: selection) { _ in Haptics.selection() }
    }
}
