import SwiftUI

struct ContentView: View {
    @Environment(SessionViewModel.self) private var sessionVM
    @State private var showSetup = false
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView(showSetup: $showSetup)
                .tabItem { Label("Home", systemImage: "house.fill") }
                .tag(0)

            HistoryView()
                .tabItem { Label("History", systemImage: "clock.fill") }
                .tag(1)

            AnalyticsView()
                .tabItem { Label("Analytics", systemImage: "chart.bar.fill") }
                .tag(2)
        }
        .sheet(isPresented: $showSetup) {
            SessionSetupSheet()
                .environment(sessionVM)
        }
        .fullScreenCover(isPresented: .init(
            get: { sessionVM.isSessionActive },
            set: { _ in }
        )) {
            ActiveSessionView()
                .environment(sessionVM)
        }
    }
}

#Preview {
    ContentView()
        .environment(AuthViewModel())
        .environment(SessionViewModel())
}
