import SwiftUI

@main
struct ChineseTableApp: App {
    @StateObject private var state = AppState()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(state)
        }
    }
}

struct RootView: View {
    @EnvironmentObject var state: AppState
    @State private var tab = 0

    var body: some View {
        Group {
            if state.mode == .user {
                TabView(selection: $tab) {
                    NavigationStack { FeatureView() }
                        .tabItem { Label("每日一菜", systemImage: "sun.max.fill") }
                        .tag(0)
                    NavigationStack { MenuView() }
                        .tabItem { Label("每日菜单", systemImage: "calendar") }
                        .tag(1)
                    NavigationStack { PantryView() }
                        .tabItem { Label("配料反推", systemImage: "shippingbox") }
                        .tag(2)
                    NavigationStack { LibraryView() }
                        .tabItem { Label("菜谱库", systemImage: "book.fill") }
                        .tag(3)
                    NavigationStack { MeView() }
                        .tabItem { Label("我的", systemImage: "person.fill") }
                        .tag(4)
                }
            } else {
                AdminRootView()
            }
        }
        .modifier(ToastModifier(text: $state.toastText))
    }
}
