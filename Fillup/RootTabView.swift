import SwiftUI

struct RootTabView: View {
    var body: some View {
        TabView {
            JarListView()
                .tabItem {
                    Label("Home", systemImage: "cylinder.split.1x2.fill")
                }

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape.fill")
                }
        }
        .tint(FUTheme.accentClay)
        .onAppear {
            let appearance = UITabBarAppearance()
            appearance.configureWithOpaqueBackground()
            appearance.backgroundColor = UIColor(FUTheme.surface)
            UITabBar.appearance().standardAppearance = appearance
            UITabBar.appearance().scrollEdgeAppearance = appearance
        }
    }
}

#Preview {
    RootTabView()
        .environmentObject(Store())
        .environmentObject(PurchaseManager())
}
