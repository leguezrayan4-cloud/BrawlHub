import SwiftUI

struct MainTabView: View {
    @State private var selection = 0
    @State private var isComparePresented = false

    private let tabBarBackground = Color(red: 0.07, green: 0.07, blue: 0.12)

    var body: some View {
        TabView(selection: $selection) {
            BrawlerListView(onCompare: { isComparePresented = true })
                .tabItem { Label("Brawlers", systemImage: "square.grid.2x2") }
                .tag(0)

            GameModesView()
                .tabItem { Label("Modes", systemImage: "map") }
                .tag(1)

            UpdatesView()
                .tabItem { Label("Mises à jour", systemImage: "newspaper") }
                .tag(2)

            AIView()
                .tabItem { Label("IA", systemImage: "sparkles") }
                .tag(3)

            ProfileHubView()
                .tabItem { Label("Réglages", systemImage: "gearshape.fill") }
                .tag(4)
        }
        .toolbarBackground(tabBarBackground, for: .tabBar)
        .toolbarBackground(.visible, for: .tabBar)
        .toolbarColorScheme(.dark, for: .tabBar)
        .sheet(isPresented: $isComparePresented) {
            BrawlerCompareView()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .onChange(of: selection) { _ in Haptics.selection() }
    }
}
