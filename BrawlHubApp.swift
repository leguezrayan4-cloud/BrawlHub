import SwiftUI

@main
struct BrawlHubApp: App {
    @AppStorage("onboardingDone") private var onboardingDone = false
    @AppStorage("appearance") private var appearance = 0
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            Group {
                if onboardingDone {
                    MainTabView()
                } else {
                    OnboardingView()
                }
            }
            .preferredColorScheme(colorScheme)
            .onChange(of: scenePhase) { phase in
                if phase == .active && onboardingDone {
                    Task { await ChangeWatcher.checkIfDue() }
                }
            }
        }
    }

    private var colorScheme: ColorScheme? {
        switch appearance {
        case 1: return .light
        case 2: return .dark
        default: return nil
        }
    }
}
