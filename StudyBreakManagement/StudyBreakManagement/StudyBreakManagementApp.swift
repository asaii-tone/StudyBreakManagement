import SwiftUI

@main
struct StudyBreakManagementApp: App {
    @StateObject private var timeManager = TimeManager()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            MainView()
                .environmentObject(timeManager)
                .onChange(of: scenePhase, initial: true) { _, phase in
                    timeManager.handleScenePhase(phase)
                }
        }
    }
}
