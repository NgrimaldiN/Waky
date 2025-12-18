import SwiftUI

@main
struct WakyApp: App {
    @StateObject private var alarmViewModel = AlarmViewModel()
    @StateObject private var soundDetector = SoundDetectorViewModel()
    
    init() {
        // Request notification permissions on app launch
        AlarmSchedulerService.shared.requestAuthorization()
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(alarmViewModel)
                .environmentObject(soundDetector)
                .preferredColorScheme(.dark)
        }
    }
}
